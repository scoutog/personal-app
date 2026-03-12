import Foundation
import SwiftUI

enum MetricKind: String, CaseIterable, Codable, Identifiable, Hashable {
    case weight
    case bodyFatPercentage
    case stepCount
    case restingHeartRate
    case vo2Max
    case exerciseMinutes
    case activeEnergy

    var id: String { rawValue }

    var title: String {
        switch self {
        case .weight:
            return "Weight"
        case .bodyFatPercentage:
            return "Body Fat"
        case .stepCount:
            return "Steps"
        case .restingHeartRate:
            return "Resting HR"
        case .vo2Max:
            return "VO2 Max"
        case .exerciseMinutes:
            return "Exercise"
        case .activeEnergy:
            return "Active Energy"
        }
    }

    var subtitle: String {
        switch self {
        case .weight:
            return "Renpho / Apple Health"
        case .bodyFatPercentage:
            return "Body composition"
        case .stepCount:
            return "Today so far"
        case .restingHeartRate:
            return "Apple Watch"
        case .vo2Max:
            return "Cardio fitness"
        case .exerciseMinutes:
            return "Apple Exercise Time"
        case .activeEnergy:
            return "Move calories"
        }
    }

    var systemImage: String {
        switch self {
        case .weight:
            return "scalemass"
        case .bodyFatPercentage:
            return "figure.stand"
        case .stepCount:
            return "figure.walk"
        case .restingHeartRate:
            return "heart"
        case .vo2Max:
            return "lungs.fill"
        case .exerciseMinutes:
            return "figure.run"
        case .activeEnergy:
            return "flame.fill"
        }
    }

    var tint: Color {
        switch self {
        case .weight:
            return Color(red: 0.12, green: 0.49, blue: 0.86)
        case .bodyFatPercentage:
            return Color(red: 0.07, green: 0.60, blue: 0.47)
        case .stepCount:
            return Color(red: 0.20, green: 0.60, blue: 0.31)
        case .restingHeartRate:
            return Color(red: 0.84, green: 0.22, blue: 0.25)
        case .vo2Max:
            return Color(red: 0.45, green: 0.31, blue: 0.78)
        case .exerciseMinutes:
            return Color(red: 0.93, green: 0.49, blue: 0.18)
        case .activeEnergy:
            return Color(red: 0.89, green: 0.38, blue: 0.14)
        }
    }

    var unitLabel: String {
        switch self {
        case .weight:
            return "lb"
        case .bodyFatPercentage:
            return "%"
        case .stepCount:
            return "steps"
        case .restingHeartRate:
            return "bpm"
        case .vo2Max:
            return "ml/kg/min"
        case .exerciseMinutes:
            return "min"
        case .activeEnergy:
            return "kcal"
        }
    }

    var isCumulative: Bool {
        switch self {
        case .stepCount, .exerciseMinutes, .activeEnergy:
            return true
        case .weight, .bodyFatPercentage, .restingHeartRate, .vo2Max:
            return false
        }
    }

    func formattedValue(_ value: Double) -> String {
        let formatter = NumberFormatter()
        formatter.locale = .current
        formatter.numberStyle = .decimal

        switch self {
        case .stepCount:
            formatter.maximumFractionDigits = 0
        case .exerciseMinutes, .activeEnergy:
            formatter.maximumFractionDigits = value < 10 ? 1 : 0
        case .weight:
            formatter.maximumFractionDigits = 1
        case .bodyFatPercentage, .restingHeartRate, .vo2Max:
            formatter.maximumFractionDigits = 1
        }

        let numeric = formatter.string(from: NSNumber(value: value)) ?? "\(value)"
        return "\(numeric)\(unitLabel == "%" ? "%" : " \(unitLabel)")"
    }
}

struct MetricSnapshot: Codable, Identifiable, Hashable {
    let kind: MetricKind
    let value: Double
    let recordedAt: Date
    let sourceName: String?

    var id: MetricKind { kind }
    var formattedValue: String { kind.formattedValue(value) }
}

struct MetricTrendPoint: Codable, Identifiable, Hashable {
    let kind: MetricKind
    let date: Date
    let value: Double

    var id: String { "\(kind.rawValue)-\(date.timeIntervalSince1970)" }
}

struct WorkoutSummary: Codable, Identifiable, Hashable {
    let id: UUID
    let activityName: String
    let startDate: Date
    let endDate: Date
    let durationMinutes: Double
    let activeEnergy: Double?
    let distanceMiles: Double?
}

struct DashboardData: Codable, Hashable {
    let snapshots: [MetricSnapshot]
    let trends: [MetricKind: [MetricTrendPoint]]
    let workouts: [WorkoutSummary]
    let lastUpdated: Date

    func snapshot(for kind: MetricKind) -> MetricSnapshot? {
        snapshots.first(where: { $0.kind == kind })
    }

    func trend(for kind: MetricKind) -> [MetricTrendPoint] {
        trends[kind] ?? []
    }
}

enum TimeRange: String, CaseIterable, Identifiable, Codable {
    case day
    case week
    case month
    case sixMonths
    case year

    var id: String { rawValue }

    var title: String {
        switch self {
        case .day:
            return "Day"
        case .week:
            return "Week"
        case .month:
            return "Month"
        case .sixMonths:
            return "6M"
        case .year:
            return "Year"
        }
    }

    func startDate(relativeTo now: Date, calendar: Calendar = .current) -> Date {
        switch self {
        case .day:
            return calendar.date(byAdding: .day, value: -1, to: now) ?? now
        case .week:
            return calendar.date(byAdding: .day, value: -7, to: now) ?? now
        case .month:
            return calendar.date(byAdding: .month, value: -1, to: now) ?? now
        case .sixMonths:
            return calendar.date(byAdding: .month, value: -6, to: now) ?? now
        case .year:
            return calendar.date(byAdding: .year, value: -1, to: now) ?? now
        }
    }
}

