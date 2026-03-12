import Foundation
import HealthKit

final class HealthKitDataProvider: HealthDataProviding {
    private let store = HKHealthStore()
    private let calendar = Calendar.current

    var isHealthDataAvailable: Bool {
        HKHealthStore.isHealthDataAvailable()
    }

    func requestAuthorization() async throws {
        guard isHealthDataAvailable else {
            throw HealthDataError.unavailable
        }

        let quantityTypes = metricKinds.compactMap(quantityType(for:))
        var readTypes = Set<HKObjectType>(quantityTypes.map { $0 as HKObjectType })
        readTypes.insert(HKObjectType.workoutType())

        try await withCheckedThrowingContinuation { continuation in
            store.requestAuthorization(toShare: Set<HKSampleType>(), read: readTypes) { success, error in
                if let error {
                    continuation.resume(throwing: error)
                    return
                }

                guard success else {
                    continuation.resume(throwing: HealthDataError.authorizationFailed)
                    return
                }

                continuation.resume(returning: ())
            }
        }

        for objectType in readTypes {
            try? await enableBackgroundDelivery(for: objectType)
        }
    }

    func loadDashboard() async throws -> DashboardData {
        guard isHealthDataAvailable else {
            throw HealthDataError.unavailable
        }

        var snapshots: [MetricSnapshot] = []
        var trends: [MetricKind: [MetricTrendPoint]] = [:]

        for kind in metricKinds {
            if let snapshot = try await loadSnapshot(for: kind) {
                snapshots.append(snapshot)
            }

            trends[kind] = try await loadTrend(for: kind, range: .month)
        }

        let workouts = try await loadRecentWorkouts(limit: 8)
        return DashboardData(snapshots: snapshots, trends: trends, workouts: workouts, lastUpdated: Date())
    }

    func loadTrend(for kind: MetricKind, range: TimeRange) async throws -> [MetricTrendPoint] {
        guard let type = quantityType(for: kind) else {
            throw HealthDataError.unsupportedMetric
        }

        return kind.isCumulative
            ? try await loadCumulativeTrend(for: kind, quantityType: type, range: range)
            : try await loadDiscreteTrend(for: kind, quantityType: type, range: range)
    }

    private var metricKinds: [MetricKind] {
        MetricKind.allCases
    }

    private func loadSnapshot(for kind: MetricKind) async throws -> MetricSnapshot? {
        if kind.isCumulative {
            return try await loadCumulativeSnapshot(for: kind)
        }

        return try await loadLatestDiscreteSnapshot(for: kind)
    }

    private func loadLatestDiscreteSnapshot(for kind: MetricKind) async throws -> MetricSnapshot? {
        guard let sample = try await latestQuantitySample(for: kind) else {
            return nil
        }

        return MetricSnapshot(
            kind: kind,
            value: displayValue(for: kind, quantity: sample.quantity),
            recordedAt: sample.endDate,
            sourceName: sample.sourceRevision.source.name
        )
    }

    private func loadCumulativeSnapshot(for kind: MetricKind) async throws -> MetricSnapshot? {
        guard let type = quantityType(for: kind) else {
            throw HealthDataError.unsupportedMetric
        }

        let endDate = Date()
        let startDate = calendar.startOfDay(for: endDate)
        let value = try await cumulativeSum(for: kind, quantityType: type, startDate: startDate, endDate: endDate) ?? 0

        return MetricSnapshot(
            kind: kind,
            value: value,
            recordedAt: endDate,
            sourceName: "Apple Health"
        )
    }

    private func latestQuantitySample(for kind: MetricKind) async throws -> HKQuantitySample? {
        guard let type = quantityType(for: kind) else {
            throw HealthDataError.unsupportedMetric
        }

        return try await withCheckedThrowingContinuation { continuation in
            let sort = NSSortDescriptor(key: HKSampleSortIdentifierEndDate, ascending: false)
            let query = HKSampleQuery(sampleType: type, predicate: nil, limit: 1, sortDescriptors: [sort]) { _, samples, error in
                if let error {
                    continuation.resume(throwing: error)
                    return
                }

                continuation.resume(returning: samples?.first as? HKQuantitySample)
            }

            store.execute(query)
        }
    }

    private func cumulativeSum(
        for kind: MetricKind,
        quantityType: HKQuantityType,
        startDate: Date,
        endDate: Date
    ) async throws -> Double? {
        try await withCheckedThrowingContinuation { continuation in
            let predicate = HKQuery.predicateForSamples(withStart: startDate, end: endDate)
            let query = HKStatisticsQuery(quantityType: quantityType, quantitySamplePredicate: predicate, options: .cumulativeSum) { _, statistics, error in
                if let error {
                    continuation.resume(throwing: error)
                    return
                }

                let value = statistics?.sumQuantity().map { self.displayValue(for: kind, quantity: $0) }
                continuation.resume(returning: value)
            }

            store.execute(query)
        }
    }

    private func loadDiscreteTrend(
        for kind: MetricKind,
        quantityType: HKQuantityType,
        range: TimeRange
    ) async throws -> [MetricTrendPoint] {
        let endDate = Date()
        let startDate = range.startDate(relativeTo: endDate)

        return try await withCheckedThrowingContinuation { continuation in
            let predicate = HKQuery.predicateForSamples(withStart: startDate, end: endDate)
            let sort = NSSortDescriptor(key: HKSampleSortIdentifierStartDate, ascending: true)
            let query = HKSampleQuery(sampleType: quantityType, predicate: predicate, limit: HKObjectQueryNoLimit, sortDescriptors: [sort]) { _, samples, error in
                if let error {
                    continuation.resume(throwing: error)
                    return
                }

                let points = (samples as? [HKQuantitySample] ?? []).map {
                    MetricTrendPoint(kind: kind, date: $0.endDate, value: self.displayValue(for: kind, quantity: $0.quantity))
                }
                continuation.resume(returning: points)
            }

            store.execute(query)
        }
    }

    private func loadCumulativeTrend(
        for kind: MetricKind,
        quantityType: HKQuantityType,
        range: TimeRange
    ) async throws -> [MetricTrendPoint] {
        let endDate = Date()
        let startDate = range.startDate(relativeTo: endDate)
        let interval: DateComponents = {
            switch range {
            case .day:
                return DateComponents(hour: 1)
            case .week, .month:
                return DateComponents(day: 1)
            case .sixMonths, .year:
                return DateComponents(weekOfYear: 1)
            }
        }()

        return try await withCheckedThrowingContinuation { continuation in
            let predicate = HKQuery.predicateForSamples(withStart: startDate, end: endDate)
            let anchorDate = calendar.startOfDay(for: startDate)
            let query = HKStatisticsCollectionQuery(
                quantityType: quantityType,
                quantitySamplePredicate: predicate,
                options: .cumulativeSum,
                anchorDate: anchorDate,
                intervalComponents: interval
            )

            query.initialResultsHandler = { _, collection, error in
                if let error {
                    continuation.resume(throwing: error)
                    return
                }

                var points: [MetricTrendPoint] = []
                collection?.enumerateStatistics(from: startDate, to: endDate) { statistics, _ in
                    let value = statistics.sumQuantity().map { self.displayValue(for: kind, quantity: $0) } ?? 0
                    points.append(MetricTrendPoint(kind: kind, date: statistics.startDate, value: value))
                }

                continuation.resume(returning: points)
            }

            store.execute(query)
        }
    }

    private func loadRecentWorkouts(limit: Int) async throws -> [WorkoutSummary] {
        try await withCheckedThrowingContinuation { continuation in
            let sort = NSSortDescriptor(key: HKSampleSortIdentifierStartDate, ascending: false)
            let query = HKSampleQuery(sampleType: HKObjectType.workoutType(), predicate: nil, limit: limit, sortDescriptors: [sort]) { _, samples, error in
                if let error {
                    continuation.resume(throwing: error)
                    return
                }

                let workouts = (samples as? [HKWorkout] ?? []).map { workout in
                    WorkoutSummary(
                        id: UUID(),
                        activityName: workout.workoutActivityType.displayName,
                        startDate: workout.startDate,
                        endDate: workout.endDate,
                        durationMinutes: workout.duration / 60,
                        activeEnergy: workout.totalEnergyBurned?.doubleValue(for: .kilocalorie()),
                        distanceMiles: workout.totalDistance?.doubleValue(for: .mile())
                    )
                }

                continuation.resume(returning: workouts)
            }

            store.execute(query)
        }
    }

    private func enableBackgroundDelivery(for objectType: HKObjectType) async throws {
        try await withCheckedThrowingContinuation { continuation in
            store.enableBackgroundDelivery(for: objectType, frequency: .immediate) { success, error in
                if let error {
                    continuation.resume(throwing: error)
                    return
                }

                if success {
                    continuation.resume(returning: ())
                } else {
                    continuation.resume(throwing: HealthDataError.authorizationFailed)
                }
            }
        }
    }

    private func quantityType(for kind: MetricKind) -> HKQuantityType? {
        switch kind {
        case .weight:
            return HKQuantityType.quantityType(forIdentifier: .bodyMass)
        case .bodyFatPercentage:
            return HKQuantityType.quantityType(forIdentifier: .bodyFatPercentage)
        case .stepCount:
            return HKQuantityType.quantityType(forIdentifier: .stepCount)
        case .restingHeartRate:
            return HKQuantityType.quantityType(forIdentifier: .restingHeartRate)
        case .vo2Max:
            return HKQuantityType.quantityType(forIdentifier: .vo2Max)
        case .exerciseMinutes:
            return HKQuantityType.quantityType(forIdentifier: .appleExerciseTime)
        case .activeEnergy:
            return HKQuantityType.quantityType(forIdentifier: .activeEnergyBurned)
        }
    }

    private func displayValue(for kind: MetricKind, quantity: HKQuantity) -> Double {
        switch kind {
        case .weight:
            return quantity.doubleValue(for: .pound())
        case .bodyFatPercentage:
            return quantity.doubleValue(for: .percent()) * 100
        case .stepCount:
            return quantity.doubleValue(for: .count())
        case .restingHeartRate:
            return quantity.doubleValue(for: HKUnit.count().unitDivided(by: .minute()))
        case .vo2Max:
            return quantity.doubleValue(for: HKUnit(from: "ml/kg*min"))
        case .exerciseMinutes:
            return quantity.doubleValue(for: .minute())
        case .activeEnergy:
            return quantity.doubleValue(for: .kilocalorie())
        }
    }
}

private extension HKWorkoutActivityType {
    var displayName: String {
        switch self {
        case .running:
            return "Running"
        case .walking:
            return "Walking"
        case .traditionalStrengthTraining:
            return "Strength Training"
        case .highIntensityIntervalTraining:
            return "HIIT"
        case .cycling:
            return "Cycling"
        case .swimming:
            return "Swimming"
        case .hiking:
            return "Hiking"
        case .yoga:
            return "Yoga"
        case .functionalStrengthTraining:
            return "Functional Strength"
        case .mixedCardio:
            return "Mixed Cardio"
        default:
            return "Workout"
        }
    }
}
