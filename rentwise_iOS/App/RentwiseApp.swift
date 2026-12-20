import SwiftUI

@main
struct RentwiseApp: App {
    private let services = AppServices.configure()
    @State private var coordinator = RootCoordinator()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(\.appConfiguration, services.configuration)
                .environment(\.analyticsService, services.analytics)
                .environment(\.keyValueStore, services.keyValueStore)
                .environment(\.propertyRepository, services.propertyRepository)
                .environment(\.searchPreferencesRepository, services.searchPreferencesRepository)
                .environment(\.urlImportService, services.urlImportService)
                .environment(\.aiProvider, services.aiProvider)
                .environment(coordinator)
                .tint(.rwAccent)
        }
    }
}
