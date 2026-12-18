import Foundation

/// Returns all locally stored properties.
struct FetchPropertiesUseCase {
    private let repository: any PropertyRepository

    init(repository: any PropertyRepository) {
        self.repository = repository
    }

    func execute() throws -> [Property] {
        try repository.fetchAll()
    }
}

/// Toggles the favorite flag of a property based on its persisted state
/// (not on the possibly stale snapshot passed in) and returns the new value.
struct ToggleFavoriteUseCase {
    private let repository: any PropertyRepository

    init(repository: any PropertyRepository) {
        self.repository = repository
    }

    func execute(property: Property) throws -> Bool {
        guard let stored = try repository.fetch(id: property.id) else {
            throw PersistenceError.propertyNotFound(id: property.id)
        }
        var updated = stored
        updated.isFavorite.toggle()
        updated.updatedAt = .now
        try repository.save(updated)
        return updated.isFavorite
    }
}

/// Moves a property through the tracking pipeline.
struct UpdatePropertyStatusUseCase {
    private let repository: any PropertyRepository

    init(repository: any PropertyRepository) {
        self.repository = repository
    }

    func execute(property: Property, status: PropertyStatus) throws {
        var updated = property
        updated.status = status
        updated.updatedAt = .now
        try repository.save(updated)
    }
}
