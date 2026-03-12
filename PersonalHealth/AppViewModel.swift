import Foundation

@MainActor
final class AppViewModel: ObservableObject {
    enum ScreenState {
        case loading
        case onboarding
        case unsupported
        case dashboard(DashboardData)
        case failure(String)
    }

    @Published private(set) var screenState: ScreenState = .loading

    let provider: any HealthDataProviding
    private let cache: LocalHealthCache
    private let defaults: UserDefaults
    private var hasBootstrapped = false

    init(
        provider: any HealthDataProviding,
        cache: LocalHealthCache,
        defaults: UserDefaults = .standard
    ) {
        self.provider = provider
        self.cache = cache
        self.defaults = defaults
    }

    func bootstrap() async {
        guard !hasBootstrapped else { return }
        hasBootstrapped = true

        if let cached = await cache.loadDashboard() {
            screenState = .dashboard(cached)
        }

        guard provider.isHealthDataAvailable else {
            screenState = .unsupported
            return
        }

        if hasRequestedAuthorization {
            await refresh()
        } else if await cache.loadDashboard() == nil {
            screenState = .onboarding
        }
    }

    func requestHealthAccess() async {
        screenState = .loading
        hasRequestedAuthorization = true

        do {
            try await provider.requestAuthorization()
            await refresh()
        } catch {
            screenState = .failure(error.localizedDescription)
        }
    }

    func refresh() async {
        guard provider.isHealthDataAvailable else {
            screenState = .unsupported
            return
        }

        do {
            let dashboard = try await provider.loadDashboard()
            await cache.save(dashboard)
            screenState = .dashboard(dashboard)
        } catch {
            if let cached = await cache.loadDashboard() {
                screenState = .dashboard(cached)
            } else {
                screenState = .failure(error.localizedDescription)
            }
        }
    }

    func showOnboarding() {
        screenState = .onboarding
    }

    private var hasRequestedAuthorization: Bool {
        get { defaults.bool(forKey: "hasRequestedHealthAuthorization") }
        set { defaults.set(newValue, forKey: "hasRequestedHealthAuthorization") }
    }
}

