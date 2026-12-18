import SwiftUI

// MARK: - Environment keys

extension EnvironmentValues {
    @Entry var appConfiguration = AppConfiguration()
    @Entry var analyticsService: any AnalyticsService = NoopAnalyticsService()
    @Entry var keyValueStore: any KeyValueStore = InMemoryKeyValueStore()
}
