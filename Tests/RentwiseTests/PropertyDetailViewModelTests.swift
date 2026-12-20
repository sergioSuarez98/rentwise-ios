import Testing
import Foundation
@testable import rentwise_iOS

@MainActor
struct PropertyDetailViewModelTests {
    private func makeViewModel(
        repository: InMemoryPropertyRepository,
        preferencesRepository: InMemorySearchPreferencesRepository = InMemorySearchPreferencesRepository(),
        propertyID: UUID
    ) -> PropertyDetailViewModel {
        PropertyDetailViewModel(
            propertyID: propertyID,
            repository: repository,
            preferencesRepository: preferencesRepository,
            analytics: NoopAnalyticsService()
        )
    }

    @Test("load maps the stored property to view data")
    func loadMapsViewData() throws {
        let repository = InMemoryPropertyRepository()
        let property = Property(
            title: "Piso en Chamberí",
            monthlyRent: 1250,
            city: "Madrid",
            district: "Chamberí",
            surfaceArea: 85,
            bedrooms: 3,
            notes: "Luminoso",
            score: 92
        )
        try repository.save(property)
        let viewModel = makeViewModel(repository: repository, propertyID: property.id)

        viewModel.load()

        #expect(viewModel.state == .loaded)
        #expect(viewModel.viewData?.title == "Piso en Chamberí")
        #expect(viewModel.viewData?.score == 92)
        #expect(viewModel.viewData?.isFavorite == false)
        #expect(viewModel.viewData?.characteristics.isEmpty == false)
        #expect(viewModel.viewData?.notes == "Luminoso")
    }

    @Test("load unknown property surfaces a friendly failure")
    func loadUnknownProperty() {
        let viewModel = makeViewModel(repository: InMemoryPropertyRepository(), propertyID: UUID())

        viewModel.load()

        guard case .failed = viewModel.state else {
            Issue.record("Expected failed state")
            return
        }
    }

    @Test("toggleFavorite flips and persists the flag")
    func toggleFavoritePersists() throws {
        let repository = InMemoryPropertyRepository()
        let property = Property(title: "Piso", monthlyRent: 1000, city: "Madrid")
        try repository.save(property)
        let viewModel = makeViewModel(repository: repository, propertyID: property.id)
        viewModel.load()

        viewModel.toggleFavorite()

        #expect(viewModel.viewData?.isFavorite == true)
        #expect(try repository.fetch(id: property.id)?.isFavorite == true)

        viewModel.toggleFavorite()

        #expect(viewModel.viewData?.isFavorite == false)
    }

    @Test("setStatus persists through the repository")
    func setStatusPersists() throws {
        let repository = InMemoryPropertyRepository()
        let property = Property(title: "Piso", monthlyRent: 1000, city: "Madrid", status: .new)
        try repository.save(property)
        let viewModel = makeViewModel(repository: repository, propertyID: property.id)
        viewModel.load()

        viewModel.setStatus(.visitScheduled)

        #expect(viewModel.viewData?.statusLabel == PropertyDetailViewModel.localizedStatus(.visitScheduled))
        #expect(try repository.fetch(id: property.id)?.status == .visitScheduled)
    }
}
