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
    let urlImportService: any URLImportService
    let aiProvider: any AIProvider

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
        let repositoryContext = persistence.repositoryContext

        let propertyRepository = SwiftDataPropertyRepository(modelContext: repositoryContext)
        #if DEBUG
        // Demo dataset so the feed is never empty during development.
        DemoContent.seedIfNeeded(repository: propertyRepository)
        #endif

        let aiProvider = makeAIProvider(configuration: configuration)

        RWLog.debug(RWLog.app, "App services configured. AI provider: \(configuration.aiProviderType). Analytics enabled: \(configuration.isFirebaseAnalyticsEnabled)")

        return AppServices(
            configuration: configuration,
            analytics: analytics,
            keyValueStore: UserDefaultsKeyValueStore(),
            propertyRepository: propertyRepository,
            searchPreferencesRepository: SwiftDataSearchPreferencesRepository(modelContext: repositoryContext),
            urlImportService: URLImportServiceImpl(),
            aiProvider: aiProvider
        )
    }

    /// Picks the AI provider from the build configuration. `claude_haiku`
    /// without a configured key falls back to the mock with a loud log:
    /// a silently missing key reads as a dead AI feature.
    private static func makeAIProvider(configuration: AppConfiguration) -> any AIProvider {
        switch configuration.aiProviderType {
        case "claude_haiku":
            guard !configuration.aiAPIKey.isEmpty else {
                RWLog.error(RWLog.app, "AIProviderType is claude_haiku but no AI_API_KEY is configured; falling back to the mock provider. Add the key to Secrets.xcconfig.")
                return MockAIProvider()
            }
            return ClaudeAIProvider(apiKey: configuration.aiAPIKey, model: configuration.aiModel)
        default:
            return MockAIProvider()
        }
    }
}
