import Charts
import SwiftUI

struct DashboardView: View {
    let dashboard: DashboardData
    let provider: any HealthDataProviding
    let refreshAction: () async -> Void

    private let columns = [GridItem(.flexible()), GridItem(.flexible())]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    header

                    LazyVGrid(columns: columns, spacing: 16) {
                        ForEach(MetricKind.allCases) { kind in
                            NavigationLink {
                                MetricDetailView(
                                    kind: kind,
                                    snapshot: dashboard.snapshot(for: kind),
                                    initialTrend: dashboard.trend(for: kind),
                                    provider: provider
                                )
                            } label: {
                                MetricCard(
                                    kind: kind,
                                    snapshot: dashboard.snapshot(for: kind),
                                    trend: dashboard.trend(for: kind)
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    VStack(alignment: .leading, spacing: 12) {
                        Text("Recent Workouts")
                            .font(.title3.weight(.semibold))

                        if dashboard.workouts.isEmpty {
                            ContentUnavailableView(
                                "No workouts yet",
                                systemImage: "figure.walk.motion",
                                description: Text("Completed workouts from Apple Health will appear here.")
                            )
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 24, style: .continuous))
                        } else {
                            VStack(spacing: 12) {
                                ForEach(dashboard.workouts) { workout in
                                    WorkoutRow(workout: workout)
                                }
                            }
                        }
                    }
                }
                .padding(20)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Dashboard")
            .refreshable {
                await refreshAction()
            }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Latest Snapshot")
                .font(.largeTitle.bold())

            Text("Updated \(dashboard.lastUpdated.formatted(date: .abbreviated, time: .shortened))")
                .foregroundStyle(.secondary)
        }
    }
}

private struct MetricCard: View {
    let kind: MetricKind
    let snapshot: MetricSnapshot?
    let trend: [MetricTrendPoint]

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top) {
                Image(systemName: kind.systemImage)
                    .font(.headline)
                    .foregroundStyle(kind.tint)
                    .padding(10)
                    .background(kind.tint.opacity(0.14), in: RoundedRectangle(cornerRadius: 14, style: .continuous))

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.tertiary)
            }

            Text(kind.title)
                .font(.headline)
                .foregroundStyle(.primary)

            if let snapshot {
                Text(snapshot.formattedValue)
                    .font(.title2.weight(.bold))
                    .foregroundStyle(.primary)

                Text(snapshot.sourceName ?? kind.subtitle)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            } else {
                Text("No data yet")
                    .font(.title3.weight(.semibold))
                Text("Grant access or sync the metric into Apple Health.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            if trend.isEmpty {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Color(.tertiarySystemFill))
                    .frame(height: 60)
                    .overlay {
                        Text("Waiting for trend data")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
            } else {
                Chart(trend) { point in
                    LineMark(
                        x: .value("Date", point.date),
                        y: .value("Value", point.value)
                    )
                    .foregroundStyle(kind.tint)
                    .interpolationMethod(.catmullRom)

                    AreaMark(
                        x: .value("Date", point.date),
                        y: .value("Value", point.value)
                    )
                    .foregroundStyle(kind.tint.opacity(0.14))
                }
                .chartXAxis(.hidden)
                .chartYAxis(.hidden)
                .frame(height: 60)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, minHeight: 240, alignment: .topLeading)
        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 26, style: .continuous))
    }
}

private struct WorkoutRow: View {
    let workout: WorkoutSummary

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "figure.run.circle.fill")
                .font(.title2)
                .foregroundStyle(Color.accentColor)

            VStack(alignment: .leading, spacing: 6) {
                Text(workout.activityName)
                    .font(.headline)

                Text(workout.startDate.formatted(date: .abbreviated, time: .shortened))
                    .foregroundStyle(.secondary)

                Text(workoutSummaryText)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            Spacer()
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private var workoutSummaryText: String {
        var parts = ["\(Int(workout.durationMinutes.rounded())) min"]

        if let energy = workout.activeEnergy {
            parts.append("\(Int(energy.rounded())) kcal")
        }

        if let distance = workout.distanceMiles {
            parts.append(String(format: "%.1f mi", distance))
        }

        return parts.joined(separator: " | ")
    }
}
