import Foundation
import SwiftData

/// Aggregates the concrete services built by the composition root.
/// Repositories are injected through the environment; use cases are cheap
/// value types that ViewModels construct from their repository.
@MainActor
struct AppServices {
    let configuration: AppConfiguration
    let analytics: any AnalyticsService
    let keyValueStore: any KeyValueStore
    let propertyRepository: any PropertyRepository
    let searchPreferencesRepository: any SearchPreferencesRepository

    static func configure() -> AppServices {
        let configuration = AppConfiguration()
        let analytics: any AnalyticsService
        if configuration.isFirebaseAnalyticsEnabled {
            analytics = NoopAnalyticsService() // Firebase adapter lands with the SPM integration
        } else {
            #if DEBUG
            analytics = LoggingAnalyticsService()
            #else
            analytics = NoopAnalyticsService()
            #endif
        }
        let persistence = PersistenceController()

        RWLog.debug(RWLog.app, "App services configured. AI provider: \(configuration.aiProviderType). Analytics enabled: \(configuration.isFirebaseAnalyticsEnabled)")

        return AppServices(
            configuration: configuration,
            analytics: analytics,
            keyValueStore: UserDefaultsKeyValueStore(),
            propertyRepository: SwiftDataPropertyRepository(modelContext: persistence.mainContext),
            searchPreferencesRepository: SwiftDataSearchPreferencesRepository(modelContext: persistence.mainContext)
        )
    }
}
