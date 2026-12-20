import Testing
import Foundation
@testable import rentwise_iOS

/// Unit tests for the deterministic matching engine (`MatchPropertiesUseCase`):
/// gating semantics, unknown-value leniency, non-gating preferences and the
/// 0–100 heuristic score.
struct PropertyFilteringTests {
    private let useCase = MatchPropertiesUseCase()

    // MARK: Fixtures

    private func makePreferences(
        maxRent: Double? = nil,
        minBedrooms: Int = 0,
        minSurfaceArea: Double? = nil,
        propertyTypes: Set<PropertyType> = [],
        city: String = "",
        districts: [String] = [],
        featureRequirements: [FeatureRequirementKey: FeatureRequirement] = [:],
        petsRequired: Bool? = nil
    ) -> SearchPreferences {
        SearchPreferences(
            city: city,
            preferredDistricts: districts,
            maxMonthlyRent: maxRent,
            minBedrooms: minBedrooms,
            minSurfaceArea: minSurfaceArea,
            propertyTypes: propertyTypes,
            featureRequirements: featureRequirements,
            petsRequired: petsRequired
        )
    }

    private func makeProperty(
        monthlyRent: Double = 1000,
        bedrooms: Int? = 2,
        surfaceArea: Double? = 80,
        propertyType: PropertyType = .apartment,
        city: String = "Madrid",
        district: String? = "Chamberí",
        features: [FeatureRequirementKey: Bool] = [:],
        allowsPets: Bool? = nil
    ) -> Property {
        var property = Property(
            title: "Test",
            monthlyRent: monthlyRent,
            city: city,
            district: district,
            surfaceArea: surfaceArea,
            bedrooms: bedrooms,
            propertyType: propertyType
        )
        property.allowsPets = allowsPets
        for (key, value) in features {
            property.setValue(value, for: key)
        }
        return property
    }

    // MARK: Hard numbers gate

    @Test("Property over budget is excluded with an unmet gate check")
    func overBudgetExcludes() {
        let preferences = makePreferences(maxRent: 900)
        let match = useCase.execute(properties: [makeProperty(monthlyRent: 1000)], preferences: preferences)[0]

        #expect(match.isExcluded)
        #expect(match.checks.contains {
            $0.criterion == .maxRent && $0.state == .unmet && $0.isGate
        })
    }

    @Test("Property within budget is not excluded")
    func withinBudgetPasses() {
        let preferences = makePreferences(maxRent: 1100)
        let match = useCase.execute(properties: [makeProperty(monthlyRent: 1000)], preferences: preferences)[0]

        #expect(!match.isExcluded)
        #expect(match.checks.contains { $0.criterion == .maxRent && $0.state == .met })
    }

    @Test("Unknown bedrooms never fail the minimum")
    func unknownBedroomsDoNotGate() {
        let preferences = makePreferences(minBedrooms: 3)
        let match = useCase.execute(properties: [makeProperty(bedrooms: nil)], preferences: preferences)[0]

        #expect(!match.isExcluded)
        #expect(match.checks.contains { $0.criterion == .minBedrooms && $0.state == .unknown })
    }

    @Test("Bedrooms below the minimum gate")
    func tooFewBedroomsGate() {
        let preferences = makePreferences(minBedrooms: 3)
        let match = useCase.execute(properties: [makeProperty(bedrooms: 1)], preferences: preferences)[0]

        #expect(match.isExcluded)
    }

    // MARK: Features

    @Test("Required feature with known false gates")
    func requiredFeatureFalseGates() {
        let preferences = makePreferences(featureRequirements: [.garage: .required])
        let match = useCase.execute(
            properties: [makeProperty(features: [.garage: false])],
            preferences: preferences
        )[0]

        #expect(match.isExcluded)
    }

    @Test("Required feature with unknown value never gates")
    func requiredFeatureUnknownDoesNotGate() {
        let preferences = makePreferences(featureRequirements: [.garage: .required])
        let match = useCase.execute(properties: [makeProperty()], preferences: preferences)[0]

        #expect(!match.isExcluded)
        #expect(match.checks.contains {
            $0.criterion == .feature(.garage) && $0.state == .unknown && $0.isGate
        })
    }

    @Test("Nice-to-have feature never gates, even when false")
    func niceToHaveDoesNotGate() {
        let preferences = makePreferences(featureRequirements: [.terrace: .niceToHave])
        let match = useCase.execute(
            properties: [makeProperty(features: [.terrace: false])],
            preferences: preferences
        )[0]

        #expect(!match.isExcluded)
        #expect(match.checks.contains { $0.criterion == .feature(.terrace) && $0.state == .unmet })
    }

    // MARK: Location

    @Test("Different city gates")
    func differentCityGates() {
        let preferences = makePreferences(city: "Barcelona")
        let match = useCase.execute(properties: [makeProperty(city: "Madrid")], preferences: preferences)[0]

        #expect(match.isExcluded)
    }

    @Test("Case-insensitive city match passes")
    func cityMatchIsCaseInsensitive() {
        let preferences = makePreferences(city: "madrid")
        let match = useCase.execute(properties: [makeProperty(city: "Madrid")], preferences: preferences)[0]

        #expect(!match.isExcluded)
    }

    @Test("Non-preferred district does not exclude, only scores lower")
    func districtIsNotAGate() {
        let preferences = makePreferences(districts: ["Retiro"])
        let match = useCase.execute(
            properties: [makeProperty(district: "Chamberí")],
            preferences: preferences
        )[0]

        #expect(!match.isExcluded)
        #expect(match.checks.contains { $0.criterion == .district && $0.state == .unmet && !$0.isGate })
    }

    // MARK: Pets

    @Test("Pets required but not allowed gates")
    func petsMismatchGates() {
        let preferences = makePreferences(petsRequired: true)
        let match = useCase.execute(
            properties: [makeProperty(allowsPets: false)],
            preferences: preferences
        )[0]

        #expect(match.isExcluded)
    }

    // MARK: Score

    @Test("Empty preferences produce no checks and no score")
    func emptyPreferencesYieldNoScore() {
        let match = useCase.execute(
            properties: [makeProperty()],
            preferences: SearchPreferences()
        )[0]

        #expect(match.checks.isEmpty)
        #expect(match.score == nil)
        #expect(!match.isExcluded)
    }

    @Test("All criteria met scores 100")
    func allMetScores100() {
        let preferences = makePreferences(
            maxRent: 1200,
            featureRequirements: [.garage: .required]
        )
        let match = useCase.execute(
            properties: [makeProperty(monthlyRent: 1000, features: [.garage: true])],
            preferences: preferences
        )[0]

        #expect(match.score == 100)
    }

    @Test("Unknown values weigh half, unmet weigh zero")
    func mixedStatesScore() {
        // maxRent met (1), garage unknown (0.5), terrace unmet (0) → 1.5/3 = 50.
        let preferences = makePreferences(
            maxRent: 1200,
            featureRequirements: [.garage: .required, .terrace: .niceToHave]
        )
        let match = useCase.execute(
            properties: [makeProperty(monthlyRent: 1000, features: [.terrace: false])],
            preferences: preferences
        )[0]

        #expect(match.score == 50)
    }

    // MARK: Sorting stays untouched

    @Test("Match preserves the input property order")
    func preservesOrder() {
        let preferences = makePreferences(maxRent: 2000)
        let first = makeProperty(monthlyRent: 900)
        let second = makeProperty(monthlyRent: 1100)

        let matches = useCase.execute(properties: [first, second], preferences: preferences)

        #expect(matches.map(\.property.id) == [first.id, second.id])
    }
}
