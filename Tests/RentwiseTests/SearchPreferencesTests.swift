import Testing
import Foundation
@testable import rentwise_iOS

/// Unit tests for search preferences use cases and persistence round-trips.
@MainActor
struct SearchPreferencesTests {
    private func makePreferences(
        city: String = "Madrid",
        maxRent: Double? = 1500,
        featureRequirements: [FeatureRequirementKey: FeatureRequirement] = [.garage: .required]
    ) -> SearchPreferences {
        SearchPreferences(
            city: city,
            preferredDistricts: ["Chamberí", "Salamanca"],
            maxMonthlyRent: maxRent,
            minBedrooms: 2,
            minSurfaceArea: 70,
            propertyTypes: [.apartment, .penthouse],
            featureRequirements: featureRequirements,
            petsRequired: nil,
            additionalRequirements: "Luminoso"
        )
    }

    @Test("SaveSearchPreferencesUseCase persists through the repository")
    func savePersists() throws {
        let repository = InMemorySearchPreferencesRepository()
        let preferences = makePreferences()

        try SaveSearchPreferencesUseCase(repository: repository).execute(preferences)

        let loaded = try LoadSearchPreferencesUseCase(repository: repository).execute()
        #expect(loaded == preferences)
    }

    @Test("Loading with no stored preferences returns nil")
    func loadReturnsNilWhenEmpty() throws {
        let repository = InMemorySearchPreferencesRepository()

        let loaded = try LoadSearchPreferencesUseCase(repository: repository).execute()

        #expect(loaded == nil)
    }

    @Test("Empty preferences are detected")
    func emptyPreferencesDetection() {
        #expect(SearchPreferences().isEmpty)
        #expect(!makePreferences().isEmpty)
        #expect(!SearchPreferences(city: "Madrid").isEmpty)
    }

    @Test("SwiftData round-trip preserves all preference fields")
    func swiftDataRoundTrip() throws {
        let persistence = PersistenceController(inMemory: true)
        let repository = SwiftDataSearchPreferencesRepository(modelContext: persistence.mainContext)
        let preferences = makePreferences()

        try repository.save(preferences)
        let loaded = try repository.load()

        #expect(loaded == preferences)
    }

    @Test("SwiftData round-trip preserves the explicit no-pets tri-state")
    func swiftDataRoundTripNoPets() throws {
        let persistence = PersistenceController(inMemory: true)
        let repository = SwiftDataSearchPreferencesRepository(modelContext: persistence.mainContext)
        var preferences = makePreferences()
        preferences.petsRequired = false

        try repository.save(preferences)
        let loaded = try repository.load()

        #expect(loaded?.petsRequired == false)
    }

    @Test("Unknown tri-state raw values fail loudly")
    func corruptedTriStateFailsLoudly() throws {
        let persistence = PersistenceController(inMemory: true)
        let context = persistence.mainContext
        context.insert(SearchPreferencesEntity(
            city: "Madrid",
            preferredDistricts: [],
            maxMonthlyRent: nil,
            minBedrooms: 0,
            minSurfaceArea: nil,
            propertyTypesRaw: [],
            featureRequirementsRaw: [:],
            petsRequiredRaw: "maybe",
            additionalRequirements: ""
        ))

        let repository = SwiftDataSearchPreferencesRepository(modelContext: context)
        #expect(throws: PersistenceError.self) {
            try repository.load()
        }
    }

    @Test("Unknown feature requirement raw values fail loudly")
    func corruptedFeatureRequirementFailsLoudly() throws {
        let persistence = PersistenceController(inMemory: true)
        let context = persistence.mainContext
        context.insert(SearchPreferencesEntity(
            city: "Madrid",
            preferredDistricts: [],
            maxMonthlyRent: nil,
            minBedrooms: 0,
            minSurfaceArea: nil,
            propertyTypesRaw: [],
            featureRequirementsRaw: ["garage": "sometimes"],
            petsRequiredRaw: nil,
            additionalRequirements: ""
        ))

        let repository = SwiftDataSearchPreferencesRepository(modelContext: context)
        #expect(throws: PersistenceError.self) {
            try repository.load()
        }
    }

    @Test("SwiftData repository updates the single preferences row")
    func swiftDataUpdateSingleRow() throws {
        let persistence = PersistenceController(inMemory: true)
        let repository = SwiftDataSearchPreferencesRepository(modelContext: persistence.mainContext)

        try repository.save(makePreferences(maxRent: 1500))
        try repository.save(makePreferences(maxRent: 2000))

        let loaded = try repository.load()
        #expect(loaded?.maxMonthlyRent == 2000)
    }

    @Test("Property SwiftData round-trip preserves all fields")
    func propertySwiftDataRoundTrip() throws {
        let persistence = PersistenceController(inMemory: true)
        let repository = SwiftDataPropertyRepository(modelContext: persistence.mainContext)
        let property = Property(
            title: "Ático con terraza",
            monthlyRent: 1800,
            city: "Madrid",
            district: "Retiro",
            surfaceArea: 95,
            bedrooms: 3,
            bathrooms: 2,
            propertyType: .penthouse,
            hasGarage: true,
            hasTerrace: true,
            hasAirConditioning: true,
            allowsPets: true,
            source: .demoDataset,
            originalURL: URL(string: "https://www.idealista.com/inmueble/123456/"),
            isFavorite: true,
            status: .contacted
        )

        try repository.save(property)
        let loaded = try repository.fetchAll()

        #expect(loaded.count == 1)
        #expect(loaded.first == property)
    }

    @Test("Saving an existing property updates it instead of duplicating")
    func saveUpdatesInsteadOfDuplicating() throws {
        let persistence = PersistenceController(inMemory: true)
        let repository = SwiftDataPropertyRepository(modelContext: persistence.mainContext)
        var property = Property(title: "Piso", monthlyRent: 1000, city: "Madrid")
        try repository.save(property)

        property.monthlyRent = 1100
        try repository.save(property)

        let loaded = try repository.fetchAll()
        #expect(loaded.count == 1)
        #expect(loaded.first?.monthlyRent == 1100)
    }
}
