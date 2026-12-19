import Testing
import Foundation
@testable import rentwise_iOS

@MainActor
struct DashboardViewModelTests {
    @Test("load maps stored properties to cards")
    func loadMapsCards() throws {
        let repository = InMemoryPropertyRepository()
        try repository.seed(DemoContent.properties.prefix(3).map { property in
            var copy = property
            copy.score = 90
            return copy
        })
        let viewModel = DashboardViewModel(repository: repository)

        viewModel.load()

        #expect(viewModel.state == .loaded)
        #expect(viewModel.cards.count == 3)
        #expect(viewModel.cards.allSatisfy { $0.score == 90 })
        #expect(viewModel.cards.allSatisfy { !$0.priceText.isEmpty })
        #expect(viewModel.cards.allSatisfy { !$0.title.isEmpty })
    }

    @Test("load with empty repository stays loaded with no cards")
    func loadEmpty() {
        let viewModel = DashboardViewModel(repository: InMemoryPropertyRepository())

        viewModel.load()

        #expect(viewModel.state == .loaded)
        #expect(viewModel.cards.isEmpty)
    }

    @Test("load does not clobber state when already loaded")
    func loadIsIdempotent() throws {
        let repository = InMemoryPropertyRepository()
        try repository.seed(DemoContent.properties)
        let viewModel = DashboardViewModel(repository: repository)
        viewModel.load()

        viewModel.load()

        #expect(viewModel.cards.count == DemoContent.properties.count)
    }

    @Test("refresh forces a reload")
    func refreshReloads() throws {
        let repository = InMemoryPropertyRepository()
        let viewModel = DashboardViewModel(repository: repository)
        viewModel.load()
        #expect(viewModel.cards.isEmpty)

        try repository.seed([DemoContent.properties[0]])
        viewModel.refresh()

        #expect(viewModel.cards.count == 1)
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
