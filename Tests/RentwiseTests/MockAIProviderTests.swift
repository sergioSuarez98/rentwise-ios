import Testing
import Foundation
@testable import rentwise_iOS

@MainActor
struct MockAIProviderTests {
    private let provider = MockAIProvider()

    private func makeProperty(
        rent: Double = 1000,
        garage: Bool? = nil
    ) -> Property {
        var property = Property(title: "Piso", monthlyRent: rent, city: "Madrid")
        property.hasGarage = garage
        return property
    }

    // MARK: - Analyze

    @Test("analyze score matches the deterministic engine")
    func scoreMatchesDeterministicEngine() async throws {
        let preferences = SearchPreferences(maxMonthlyRent: 1200, featureRequirements: [.garage: .required])
        var property = makeProperty(rent: 1000)
        property.hasGarage = false

        let analysis = try await provider.analyze(property, preferences: preferences)

        let deterministic = MatchPropertiesUseCase().execute(properties: [property], preferences: preferences).first?.score
        #expect(analysis.score == deterministic)
        #expect(analysis.score == 50) // rent met, garage unmet
    }

    @Test("analyze with empty preferences throws (nothing to score against)")
    func analyzeWithEmptyPreferencesThrows() async {
        do {
            _ = try await provider.analyze(makeProperty(), preferences: SearchPreferences())
            Issue.record("Expected an error")
        } catch {
            #expect(error is AIProviderError)
        }
    }

    @Test("analyze summary names an unmet criterion")
    func summaryNamesUnmetCriterion() async throws {
        let preferences = SearchPreferences(maxMonthlyRent: 500)
        let analysis = try await provider.analyze(makeProperty(rent: 1000), preferences: preferences)

        let summary = try #require(analysis.summary)
        #expect(summary.contains(MatchCriterion.maxRent.localizedName))
    }

    @Test("analyze summary mentions undisclosed criteria")
    func summaryMentionsUnknownCriteria() async throws {
        let preferences = SearchPreferences(featureRequirements: [.garage: .required])
        let analysis = try await provider.analyze(makeProperty(), preferences: preferences)

        let summary = try #require(analysis.summary)
        #expect(summary.contains(FeatureRequirementKey.garage.localizedName))
    }

    // MARK: - Enrich

    @Test("enrich extracts positive and negative features from the listing text")
    func enrichExtractsFeatures() async throws {
        let draft = PropertyDraft(title: "Piso en Madrid")
        let text = """
        Piso de 85 m2 con ascensor y aire acondicionado, totalmente amueblado. \
        Dispone de trastero y plaza de garaje en el mismo edificio. \
        No se admiten mascotas. Alquiler de larga duración.
        """

        let enriched = try await provider.enrich(draft, pageText: text)

        #expect(enriched.hasElevator == true)
        #expect(enriched.hasAirConditioning == true)
        #expect(enriched.isFurnished == true)
        #expect(enriched.hasStorageRoom == true)
        #expect(enriched.hasGarage == true)
        #expect(enriched.allowsPets == false)
        #expect(enriched.isLongTermRental == true)
        #expect(enriched.hasTerrace == nil) // not mentioned → unknown
    }

    @Test("enrich honors negative patterns over positive ones")
    func enrichNegativeWins() async throws {
        let draft = PropertyDraft(title: "Piso sin ascensor")
        let text = "El edificio tiene ascensor, pero este piso sin ascensor es más barato."

        let enriched = try await provider.enrich(draft, pageText: text)

        #expect(enriched.hasElevator == false)
    }

    @Test("enrich never overwrites values the parser already extracted")
    func enrichKeepsParsedValues() async throws {
        var draft = PropertyDraft(title: "Piso")
        draft.hasElevator = false
        let text = "Piso con ascensor y terraza."

        let enriched = try await provider.enrich(draft, pageText: text)

        #expect(enriched.hasElevator == false)
        #expect(enriched.hasTerrace == true)
    }

    @Test("enrich without page text returns the draft untouched")
    func enrichWithoutText() async throws {
        let draft = PropertyDraft(title: "Piso")

        let enriched = try await provider.enrich(draft, pageText: nil)

        #expect(enriched == draft)
    }

    @Test("enrich folds diacritics before matching")
    func enrichFoldsDiacritics() async throws {
        let draft = PropertyDraft(title: "Piso")
        // Unaccented haystack must still match accented keywords.
        let text = "Piso con garaje, trastero y Aire Acondicionado. Reformado en 2023."

        let enriched = try await provider.enrich(draft, pageText: text)

        #expect(enriched.hasGarage == true)
        #expect(enriched.hasStorageRoom == true)
        #expect(enriched.hasAirConditioning == true)
        #expect(enriched.isRenovated == true)
    }
}

// MARK: - AnalyzePropertyUseCase

@MainActor
struct AnalyzePropertyUseCaseTests {
    private func makeProperty() -> Property {
        Property(title: "Piso", monthlyRent: 1000, city: "Madrid")
    }

    @Test("returns the provider analysis when it succeeds")
    func returnsProviderAnalysis() async {
        let preferences = SearchPreferences(maxMonthlyRent: 1200)
        let analysis = AIAnalysis(score: 88, summary: "Encaja bien")
        let useCase = AnalyzePropertyUseCase(provider: StubAIProvider(analysis: analysis))

        let result = await useCase.execute(property: makeProperty(), preferences: preferences)

        #expect(result == analysis)
    }

    @Test("falls back to the deterministic score when the provider fails")
    func fallsBackToDeterministicScore() async {
        let preferences = SearchPreferences(maxMonthlyRent: 1200)
        let useCase = AnalyzePropertyUseCase(provider: StubAIProvider(error: AIProviderError.invalidResponse))

        let result = await useCase.execute(property: makeProperty(), preferences: preferences)

        #expect(result?.score == 100) // rent met, only criterion
        #expect(result?.summary == nil)
    }

    @Test("returns nil with empty preferences (nothing to score against)")
    func emptyPreferencesReturnNil() async {
        let useCase = AnalyzePropertyUseCase(provider: StubAIProvider(analysis: AIAnalysis(score: 88, summary: "x")))

        let result = await useCase.execute(property: makeProperty(), preferences: SearchPreferences())

        #expect(result == nil)
    }
}
