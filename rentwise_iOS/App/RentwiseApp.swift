import SwiftUI

@main
struct RentwiseApp: App {
    private let dependencies = AppDependencies.configure()
    @State private var coordinator = RootCoordinator()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(\.appConfiguration, dependencies.configuration)
                .environment(\.analyticsService, dependencies.analytics)
                .environment(\.keyValueStore, dependencies.keyValueStore)
                .environment(coordinator)
                .tint(.rwAccent)
        }
    }
}
