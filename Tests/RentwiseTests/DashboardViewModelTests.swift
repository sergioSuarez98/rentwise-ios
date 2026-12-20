import Testing
import Foundation
@testable import rentwise_iOS

@MainActor
struct DashboardViewModelTests {
    private func makeViewModel(
        repository: InMemoryPropertyRepository,
        preferences: SearchPreferences? = nil
    ) -> DashboardViewModel {
        let preferencesRepository = InMemorySearchPreferencesRepository()
        if let preferences {
            try? preferencesRepository.save(preferences)
        }
        return DashboardViewModel(
            repository: repository,
            preferencesRepository: preferencesRepository
        )
    }

    private func makePreferences(maxRent: Double?) -> SearchPreferences {
        SearchPreferences(maxMonthlyRent: maxRent)
    }

    @Test("load maps stored properties to cards")
    func loadMapsCards() throws {
        let repository = InMemoryPropertyRepository()
        try repository.seed(DemoContent.properties.prefix(3).map { property in
            var copy = property
            copy.score = 90
            return copy
        })
        let viewModel = makeViewModel(repository: repository)

        viewModel.load()

        #expect(viewModel.state == .loaded)
        #expect(viewModel.cards.count == 3)
        #expect(viewModel.cards.allSatisfy { $0.score == 90 })
        #expect(viewModel.cards.allSatisfy { !$0.priceText.isEmpty })
        #expect(viewModel.cards.allSatisfy { !$0.title.isEmpty })
    }

    @Test("load with empty repository stays loaded with no cards")
    func loadEmpty() {
        let viewModel = makeViewModel(repository: InMemoryPropertyRepository())

        viewModel.load()

        #expect(viewModel.state == .loaded)
        #expect(viewModel.cards.isEmpty)
    }

    @Test("load recomputes on tab re-entry (preferences may have changed)")
    func loadIsIdempotent() throws {
        let repository = InMemoryPropertyRepository()
        try repository.seed(DemoContent.properties)
        let viewModel = makeViewModel(repository: repository)
        viewModel.load()

        viewModel.load()

        #expect(viewModel.cards.count == DemoContent.properties.count)
    }

    @Test("refresh forces a reload")
    func refreshReloads() throws {
        let repository = InMemoryPropertyRepository()
        let viewModel = makeViewModel(repository: repository)
        viewModel.load()
        #expect(viewModel.cards.isEmpty)

        try repository.seed([DemoContent.properties[0]])
        viewModel.refresh()

        #expect(viewModel.cards.count == 1)
    }

    @Test("without preferences the feed shows every property with its stored score")
    func noPreferencesShowsAll() throws {
        let repository = InMemoryPropertyRepository()
        try repository.seed(DemoContent.properties)
        let viewModel = makeViewModel(repository: repository)

        viewModel.load()

        #expect(!viewModel.hasPreferences)
        #expect(viewModel.cards.count == DemoContent.properties.count)
        // Falls back to the stored score (demo dataset is pre-scored).
        #expect(viewModel.cards.allSatisfy { $0.score != nil })
    }

    @Test("with preferences the feed excludes properties that fail the gate")
    func preferencesFilterTheFeed() throws {
        let repository = InMemoryPropertyRepository()
        // Demo rents range 820–2100; a 1000 € budget keeps a subset.
        try repository.seed(DemoContent.properties)
        let viewModel = makeViewModel(repository: repository, preferences: makePreferences(maxRent: 1000))

        viewModel.load()

        #expect(viewModel.hasPreferences)
        let expected = DemoContent.properties.filter { $0.monthlyRent <= 1000 }.count
        #expect(viewModel.matchingCount == expected)
        #expect(viewModel.cards.count == expected)
        #expect(viewModel.cards.allSatisfy { $0.score != nil })
    }

    @Test("switching to the full feed shows all properties even with preferences")
    func showAllKeepsExcludedVisible() throws {
        let repository = InMemoryPropertyRepository()
        try repository.seed(DemoContent.properties)
        let viewModel = makeViewModel(repository: repository, preferences: makePreferences(maxRent: 1000))
        viewModel.load()
        let matchingCount = viewModel.matchingCount

        viewModel.showsOnlyMatching = false
        viewModel.load()

        #expect(viewModel.cards.count == DemoContent.properties.count)
        #expect(viewModel.matchingCount == matchingCount)
    }

    @Test("reload picks up preferences saved after the first load")
    func reloadPicksUpNewPreferences() throws {
        let repository = InMemoryPropertyRepository()
        try repository.seed(DemoContent.properties)
        let preferencesRepository = InMemorySearchPreferencesRepository()
        let viewModel = DashboardViewModel(repository: repository, preferencesRepository: preferencesRepository)
        viewModel.load()
        #expect(!viewModel.hasPreferences)

        try preferencesRepository.save(makePreferences(maxRent: 1000))
        viewModel.load()

        #expect(viewModel.hasPreferences)
        #expect(viewModel.cards.count < DemoContent.properties.count)
    }

    @Test("card meta line joins bedrooms, surface and type")
    func cardMetaText() {
        let property = Property(
            title: "Test",
            monthlyRent: 1000,
            city: "Madrid",
            surfaceArea: 85,
            bedrooms: 3,
            propertyType: .apartment
        )

        let card = PropertyCard(property: property)

        #expect(card.metaText?.contains("3") == true)
        #expect(card.metaText?.contains("85") == true)
    }
}
