import SwiftUI

@main
struct PersonalHealthApp: App {
    @StateObject private var viewModel = AppViewModel(
        provider: HealthKitDataProvider(),
        cache: LocalHealthCache()
    )

    var body: some Scene {
        WindowGroup {
            RootView(viewModel: viewModel)
        }
    }
}
