import SwiftUI

// MARK: - Environment keys

extension EnvironmentValues {
    @Entry var appConfiguration = AppConfiguration()
    @Entry var analyticsService: any AnalyticsService = NoopAnalyticsService()
    @Entry var keyValueStore: any KeyValueStore = InMemoryKeyValueStore()
    @Entry var propertyRepository: any PropertyRepository = InMemoryPropertyRepository()
    @Entry var searchPreferencesRepository: any SearchPreferencesRepository = InMemorySearchPreferencesRepository()
    @Entry var urlImportService: any URLImportService = MockURLImportService()
    @Entry var aiProvider: any AIProvider = MockAIProvider()
}
