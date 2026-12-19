import Foundation

/// In-memory repository implementations for previews, mock-driven screens
/// and unit tests. They conform to the same Domain protocols as the
/// SwiftData implementations, so swapping them is transparent.
/// Note: not thread-safe by design (main-thread/preview usage only).
final class InMemoryPropertyRepository: PropertyRepository {
    private var storage: [UUID: Property] = [:]

    func fetchAll() throws -> [Property] {
        storage.values.sorted { $0.createdAt > $1.createdAt }
    }

    func fetchFavorites() throws -> [Property] {
        try fetchAll().filter(\.isFavorite)
    }

    func fetch(id: UUID) throws -> Property? {
        storage[id]
    }

    func save(_ property: Property) throws {
        storage[property.id] = property
    }

    func delete(id: UUID) throws {
        storage.removeValue(forKey: id)
    }

    /// Test helper.
    func seed(_ properties: [Property]) {
        properties.forEach { storage[$0.id] = $0 }
    }
}

final class InMemorySearchPreferencesRepository: SearchPreferencesRepository {
    private var preferences: SearchPreferences?

    func load() throws -> SearchPreferences? {
        preferences
    }

    func save(_ preferences: SearchPreferences) throws {
        self.preferences = preferences
    }
}
