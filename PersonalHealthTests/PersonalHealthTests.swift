import XCTest
@testable import PersonalHealth

final class PersonalHealthTests: XCTestCase {
    func testTimeRangeMonthStartsBeforeNow() {
        let now = Date()
        XCTAssertLessThan(TimeRange.month.startDate(relativeTo: now), now)
    }

    func testDashboardSnapshotLookupFindsMatchingMetric() {
        let snapshot = MetricSnapshot(kind: .weight, value: 180.2, recordedAt: Date(), sourceName: "Renpho")
        let dashboard = DashboardData(snapshots: [snapshot], trends: [:], workouts: [], lastUpdated: Date())

        XCTAssertEqual(dashboard.snapshot(for: .weight), snapshot)
        XCTAssertNil(dashboard.snapshot(for: .vo2Max))
    }
}
