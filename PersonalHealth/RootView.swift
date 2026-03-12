import SwiftUI

struct RootView: View {
    @StateObject var viewModel: AppViewModel

    var body: some View {
        Group {
            switch viewModel.screenState {
            case .loading:
                ProgressView("Loading your dashboard...")
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(Color(.systemGroupedBackground))

            case .onboarding:
                OnboardingView {
                    await viewModel.requestHealthAccess()
                }

            case .unsupported:
                ContentUnavailableView(
                    "HealthKit Unavailable",
                    systemImage: "iphone.slash",
                    description: Text("This app needs Apple Health on a supported iPhone.")
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Color(.systemGroupedBackground))

            case .failure(let message):
                VStack(spacing: 16) {
                    ContentUnavailableView(
                        "Couldn't Load Health Data",
                        systemImage: "exclamationmark.triangle",
                        description: Text(message)
                    )

                    Button("Try Again") {
                        Task {
                            await viewModel.refresh()
                        }
                    }
                    .buttonStyle(.borderedProminent)

                    Button("Back to Onboarding") {
                        viewModel.showOnboarding()
                    }
                }
                .padding()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Color(.systemGroupedBackground))

            case .dashboard(let dashboard):
                DashboardView(
                    dashboard: dashboard,
                    provider: viewModel.provider,
                    refreshAction: {
                        await viewModel.refresh()
                    }
                )
            }
        }
        .task {
            await viewModel.bootstrap()
        }
    }
}

#Preview {
    RootView(
        viewModel: AppViewModel(
            provider: PreviewHealthDataProvider(),
            cache: LocalHealthCache()
        )
    )
}

private struct PreviewHealthDataProvider: HealthDataProviding {
    var isHealthDataAvailable: Bool { true }

    func requestAuthorization() async throws {}

    func loadDashboard() async throws -> DashboardData {
        let now = Date()
        let snapshots = MetricKind.allCases.map {
            MetricSnapshot(kind: $0, value: previewValue(for: $0), recordedAt: now, sourceName: "Preview")
        }

        let trends = Dictionary(uniqueKeysWithValues: MetricKind.allCases.map { kind in
            let points = (0..<12).map { offset in
                MetricTrendPoint(
                    kind: kind,
                    date: Calendar.current.date(byAdding: .day, value: -(11 - offset), to: now) ?? now,
                    value: previewValue(for: kind) + Double(offset) * 0.4
                )
            }
            return (kind, points)
        })

        let workouts = [
            WorkoutSummary(
                id: UUID(),
                activityName: "Running",
                startDate: now.addingTimeInterval(-7200),
                endDate: now.addingTimeInterval(-5400),
                durationMinutes: 30,
                activeEnergy: 321,
                distanceMiles: 3.1
            )
        ]

        return DashboardData(snapshots: snapshots, trends: trends, workouts: workouts, lastUpdated: now)
    }

    func loadTrend(for kind: MetricKind, range: TimeRange) async throws -> [MetricTrendPoint] {
        (try await loadDashboard()).trend(for: kind)
    }

    private func previewValue(for kind: MetricKind) -> Double {
        switch kind {
        case .weight:
            return 181.4
        case .bodyFatPercentage:
            return 23.8
        case .stepCount:
            return 9240
        case .restingHeartRate:
            return 58
        case .vo2Max:
            return 41.3
        case .exerciseMinutes:
            return 34
        case .activeEnergy:
            return 612
        }
    }
}
