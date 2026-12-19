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

/// Returns a single stored property by id.
struct FetchPropertyUseCase {
    private let repository: any PropertyRepository

    init(repository: any PropertyRepository) {
        self.repository = repository
    }

    func execute(id: UUID) throws -> Property? {
        try repository.fetch(id: id)
    }
}

/// Persists a property (insert or update).
struct SavePropertyUseCase {
    private let repository: any PropertyRepository

    init(repository: any PropertyRepository) {
        self.repository = repository
    }

    func execute(_ property: Property) throws {
        try repository.save(property)
    }
}

/// Moves a property through the tracking pipeline, based on its persisted
/// state (consistent with `ToggleFavoriteUseCase`: the snapshot passed by the
/// caller is only used to look the property up, never to overwrite fields).
struct UpdatePropertyStatusUseCase {
    private let repository: any PropertyRepository

    init(repository: any PropertyRepository) {
        self.repository = repository
    }

    func execute(id: UUID, status: PropertyStatus) throws {
        guard let stored = try repository.fetch(id: id) else {
            throw PersistenceError.propertyNotFound(id: id)
        }
        var updated = stored
        updated.status = status
        updated.updatedAt = .now
        try repository.save(updated)
    }
}
