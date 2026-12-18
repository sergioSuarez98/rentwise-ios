import Testing
import Foundation
@testable import rentwise_iOS

/// Unit tests for property use cases against an in-memory repository.
@MainActor
struct PropertyUseCasesTests {
    private func makeProperty(
        isFavorite: Bool = false,
        status: PropertyStatus = .new
    ) -> Property {
        Property(
            title: "Piso en Chamberí",
            monthlyRent: 1250,
            city: "Madrid",
            district: "Chamberí",
            surfaceArea: 85,
            bedrooms: 3,
            isFavorite: isFavorite,
            status: status
        )
    }

    @Test("FetchPropertiesUseCase returns stored properties")
    func fetchReturnsStoredProperties() throws {
        let repository = InMemoryPropertyRepository()
        let property = makeProperty()
        try repository.save(property)

        let result = try FetchPropertiesUseCase(repository: repository).execute()

        #expect(result.count == 1)
        #expect(result.first?.id == property.id)
    }

    @Test("ToggleFavoriteUseCase flips the flag and persists it")
    func toggleFavoritePersists() throws {
        let repository = InMemoryPropertyRepository()
        let property = makeProperty(isFavorite: false)
        try repository.save(property)

        let newValue = try ToggleFavoriteUseCase(repository: repository).execute(property: property)

        #expect(newValue == true)
        let stored = try repository.fetchAll().first { $0.id == property.id }
        #expect(stored?.isFavorite == true)
    }

    @Test("ToggleFavoriteUseCase called twice restores the original value")
    func toggleFavoriteTwiceRestores() throws {
        let repository = InMemoryPropertyRepository()
        let property = makeProperty(isFavorite: false)
        try repository.save(property)
        let useCase = ToggleFavoriteUseCase(repository: repository)

        _ = try useCase.execute(property: property)
        let second = try useCase.execute(property: property)

        #expect(second == false)
    }

    @Test("UpdatePropertyStatusUseCase persists the new status")
    func updateStatusPersists() throws {
        let repository = InMemoryPropertyRepository()
        let property = makeProperty(status: .new)
        try repository.save(property)

        try UpdatePropertyStatusUseCase(repository: repository)
            .execute(property: property, status: .visitScheduled)

        let stored = try repository.fetchAll().first { $0.id == property.id }
        #expect(stored?.status == .visitScheduled)
    }

    @Test("FetchFavoritesUseCase-like behavior: only favorites are returned")
    func fetchFavoritesFilters() throws {
        let repository = InMemoryPropertyRepository()
        let favorite = makeProperty(isFavorite: true)
        let regular = makeProperty(isFavorite: false)
        try repository.save(favorite)
        try repository.save(regular)

        let favorites = try repository.fetchFavorites()

        #expect(favorites.count == 1)
        #expect(favorites.first?.id == favorite.id)
    }
}
