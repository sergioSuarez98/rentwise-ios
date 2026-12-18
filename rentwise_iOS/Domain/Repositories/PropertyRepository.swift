import Foundation

/// Persistence abstraction for properties. Implemented in the Data layer
/// (SwiftData); test doubles live in the test targets.
protocol PropertyRepository {
    func fetchAll() throws -> [Property]
    func fetch(id: UUID) throws -> Property?
    func fetchFavorites() throws -> [Property]
    func save(_ property: Property) throws
    func delete(id: UUID) throws
}

/// Persistence abstraction for the user's search preferences.
protocol SearchPreferencesRepository {
    func load() throws -> SearchPreferences?
    func save(_ preferences: SearchPreferences) throws
}
