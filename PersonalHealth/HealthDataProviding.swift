import Foundation

protocol HealthDataProviding {
    var isHealthDataAvailable: Bool { get }

    func requestAuthorization() async throws
    func loadDashboard() async throws -> DashboardData
    func loadTrend(for kind: MetricKind, range: TimeRange) async throws -> [MetricTrendPoint]
}

enum HealthDataError: LocalizedError {
    case unavailable
    case authorizationFailed
    case unsupportedMetric

    var errorDescription: String? {
        switch self {
        case .unavailable:
            return "Health data is not available on this device."
        case .authorizationFailed:
            return "Apple Health access was not granted."
        case .unsupportedMetric:
            return "That metric is not supported in this version."
        }
    }
}

