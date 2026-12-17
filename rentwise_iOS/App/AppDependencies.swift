import Foundation

/// Composition root: the only place where concrete implementations are
/// instantiated and wired to their protocols.
@MainActor
enum AppDependencies {
    struct Container {
        let configuration: AppConfiguration
        let analytics: any AnalyticsService
        let keyValueStore: any KeyValueStore
    }

    static func configure() -> Container {
        let configuration = AppConfiguration()
        let analytics: any AnalyticsService
        if configuration.isFirebaseAnalyticsEnabled {
            analytics = makeFirebaseAnalyticsService()
        } else {
            #if DEBUG
            analytics = LoggingAnalyticsService()
            #else
            analytics = NoopAnalyticsService()
            #endif
        }
        let keyValueStore = UserDefaultsKeyValueStore()

        RWLog.debug(RWLog.app, "Dependencies configured. AI provider: \(configuration.aiProviderType). Analytics enabled: \(configuration.isFirebaseAnalyticsEnabled)")

        return Container(
            configuration: configuration,
            analytics: analytics,
            keyValueStore: keyValueStore
        )
    }

    /// Firebase adapter factory. Isolated here so the rest of the app never
    /// references the Firebase SDK. Returns the no-op service until the
    /// Firebase package is integrated (Phase 9) or credentials are absent.
    private static func makeFirebaseAnalyticsService() -> any AnalyticsService {
        NoopAnalyticsService()
    }
}
