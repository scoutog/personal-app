import Foundation

actor LocalHealthCache {
    private let fileManager: FileManager
    private let cacheURL: URL
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    init(fileManager: FileManager = .default) {
        self.fileManager = fileManager

        let baseURL = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? fileManager.urls(for: .cachesDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSTemporaryDirectory(), isDirectory: true)

        let directoryURL = baseURL.appendingPathComponent("PersonalHealth", isDirectory: true)
        self.cacheURL = directoryURL.appendingPathComponent("dashboard-cache.json")

        encoder.dateEncodingStrategy = .iso8601
        decoder.dateDecodingStrategy = .iso8601
    }

    func loadDashboard() -> DashboardData? {
        guard fileManager.fileExists(atPath: cacheURL.path) else {
            return nil
        }

        do {
            let data = try Data(contentsOf: cacheURL)
            return try decoder.decode(DashboardData.self, from: data)
        } catch {
            return nil
        }
    }

    func save(_ dashboard: DashboardData) {
        let directoryURL = cacheURL.deletingLastPathComponent()

        do {
            try fileManager.createDirectory(at: directoryURL, withIntermediateDirectories: true, attributes: nil)
            let data = try encoder.encode(dashboard)
            try data.write(to: cacheURL, options: [.atomic])
        } catch {
            return
        }
    }
}
