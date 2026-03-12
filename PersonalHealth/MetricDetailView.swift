import Charts
import SwiftUI

struct MetricDetailView: View {
    let kind: MetricKind
    let snapshot: MetricSnapshot?
    let initialTrend: [MetricTrendPoint]
    let provider: any HealthDataProviding

    @State private var selectedRange: TimeRange = .month
    @State private var trend: [MetricTrendPoint]
    @State private var isLoading = false
    @State private var errorMessage: String?

    init(
        kind: MetricKind,
        snapshot: MetricSnapshot?,
        initialTrend: [MetricTrendPoint],
        provider: any HealthDataProviding
    ) {
        self.kind = kind
        self.snapshot = snapshot
        self.initialTrend = initialTrend
        self.provider = provider
        _trend = State(initialValue: initialTrend)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                summaryCard

                Picker("Range", selection: $selectedRange) {
                    ForEach(TimeRange.allCases) { range in
                        Text(range.title).tag(range)
                    }
                }
                .pickerStyle(.segmented)

                VStack(alignment: .leading, spacing: 12) {
                    Text("Trend")
                        .font(.title3.weight(.semibold))

                    if trend.isEmpty && !isLoading {
                        ContentUnavailableView(
                            "No \(kind.title) data",
                            systemImage: kind.systemImage,
                            description: Text("Once Apple Health has data for this metric, it will appear here.")
                        )
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 18)
                        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 24, style: .continuous))
                    } else {
                        Chart(trend) { point in
                            if kind.isCumulative {
                                BarMark(
                                    x: .value("Date", point.date),
                                    y: .value("Value", point.value)
                                )
                                .foregroundStyle(kind.tint.gradient)
                            } else {
                                LineMark(
                                    x: .value("Date", point.date),
                                    y: .value("Value", point.value)
                                )
                                .foregroundStyle(kind.tint)
                                .interpolationMethod(.catmullRom)

                                PointMark(
                                    x: .value("Date", point.date),
                                    y: .value("Value", point.value)
                                )
                                .foregroundStyle(kind.tint)
                            }
                        }
                        .frame(height: 280)
                        .padding()
                        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 28, style: .continuous))
                    }
                }

                if let errorMessage {
                    Text(errorMessage)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                if !trend.isEmpty {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Recent Entries")
                            .font(.title3.weight(.semibold))

                        ForEach(Array(trend.suffix(8).reversed())) { point in
                            HStack {
                                Text(point.date.formatted(date: .abbreviated, time: selectedRange == .day ? .shortened : .omitted))
                                    .foregroundStyle(.secondary)
                                Spacer()
                                Text(kind.formattedValue(point.value))
                                    .fontWeight(.semibold)
                            }
                            .padding(.vertical, 4)
                        }
                    }
                    .padding(20)
                    .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 24, style: .continuous))
                }
            }
            .padding(20)
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle(kind.title)
        .navigationBarTitleDisplayMode(.inline)
        .task(id: selectedRange) {
            await loadTrend()
        }
    }

    private var summaryCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label(kind.title, systemImage: kind.systemImage)
                .font(.headline)
                .foregroundStyle(kind.tint)

            if let snapshot {
                Text(snapshot.formattedValue)
                    .font(.system(size: 34, weight: .bold, design: .rounded))

                Text("Updated \(snapshot.recordedAt.formatted(date: .abbreviated, time: .shortened))")
                    .foregroundStyle(.secondary)

                if let sourceName = snapshot.sourceName {
                    Text("Source: \(sourceName)")
                        .foregroundStyle(.secondary)
                }
            } else {
                Text("No data yet")
                    .font(.title2.weight(.bold))
                Text("This metric will appear after Apple Health has data and permission has been granted.")
                    .foregroundStyle(.secondary)
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 28, style: .continuous))
    }

    private func loadTrend() async {
        isLoading = true
        errorMessage = nil

        do {
            trend = try await provider.loadTrend(for: kind, range: selectedRange)
        } catch {
            errorMessage = error.localizedDescription
        }

        isLoading = false
    }
}
