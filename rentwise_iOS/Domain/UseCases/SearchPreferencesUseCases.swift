import Foundation

/// Loads the persisted search preferences, if any.
struct LoadSearchPreferencesUseCase {
    private let repository: any SearchPreferencesRepository

    init(repository: any SearchPreferencesRepository) {
        self.repository = repository
    }

    func execute() throws -> SearchPreferences? {
        try repository.load()
    }
}

/// Persists the user's search preferences.
struct SaveSearchPreferencesUseCase {
    private let repository: any SearchPreferencesRepository

    init(repository: any SearchPreferencesRepository) {
        self.repository = repository
    }

    func execute(_ preferences: SearchPreferences) throws {
        try repository.save(preferences)
    }
}
