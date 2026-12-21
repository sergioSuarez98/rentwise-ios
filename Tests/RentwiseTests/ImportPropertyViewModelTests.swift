import Testing
import Foundation
@testable import rentwise_iOS

@MainActor
struct ImportPropertyViewModelTests {
    private func makeViewModel(
        repository: InMemoryPropertyRepository = InMemoryPropertyRepository(),
        importService: any URLImportService = MockURLImportService(),
        aiProvider: any AIProvider = MockAIProvider(),
        preferencesRepository: InMemorySearchPreferencesRepository = InMemorySearchPreferencesRepository()
    ) -> ImportPropertyViewModel {
        ImportPropertyViewModel(
            importService: importService,
            aiProvider: aiProvider,
            repository: repository,
            preferencesRepository: preferencesRepository,
            analytics: NoopAnalyticsService()
        )
    }

    @Test("analyze prefills the form from the fetched draft")
    func analyzePrefillsForm() async {
        let viewModel = makeViewModel(importService: MockURLImportService(draft: PropertyDraft(
            title: "Alquiler de piso en Romeo, Leopoldo, Las Fuentes, Zaragoza",
            monthlyRent: 1250,
            city: "Zaragoza"
        )))
        viewModel.urlText = "https://www.example.com/inmueble/123"

        await viewModel.analyzeURL()

        #expect(viewModel.errorMessage == nil)
        #expect(viewModel.titleText == "Alquiler de piso en Romeo, Leopoldo, Las Fuentes, Zaragoza")
        #expect(viewModel.cityText == "Zaragoza")
        #expect(viewModel.rentText == "1250")
    }

    @Test("analyze prefills surface and bedrooms from the draft")
    func analyzePrefillsSurfaceAndBedrooms() async {
        let viewModel = makeViewModel(importService: MockURLImportService(draft: PropertyDraft(
            title: "Piso en Madrid",
            monthlyRent: 1000,
            city: "Madrid",
            surfaceArea: 85,
            bedrooms: 3
        )))
        viewModel.urlText = "https://www.example.com/inmueble/123"

        await viewModel.analyzeURL()

        #expect(viewModel.surfaceAreaText == "85")
        #expect(viewModel.bedroomsText == "3")
    }

    @Test("save persists surface and bedrooms")
    func savePersistsSurfaceAndBedrooms() async throws {
        let repository = InMemoryPropertyRepository()
        let viewModel = makeViewModel(repository: repository)
        viewModel.titleText = "Piso"
        viewModel.cityText = "Madrid"
        viewModel.rentText = "1000"
        viewModel.surfaceAreaText = "62"
        viewModel.bedroomsText = "2"

        let id = await viewModel.save()

        let saved = try repository.fetch(id: id!)
        #expect(saved?.surfaceArea == 62)
        #expect(saved?.bedrooms == 2)
    }

    @Test("parse accepts both decimal separators and Spanish thousands regardless of locale")
    func parseIsLocaleTolerant() async throws {
        let repository = InMemoryPropertyRepository()
        let viewModel = makeViewModel(repository: repository)
        viewModel.titleText = "Piso"
        viewModel.cityText = "Madrid"

        // Dot as decimal separator (es-locale devices typing "62.5").
        viewModel.rentText = "1.250"
        viewModel.surfaceAreaText = "62.5"
        var id = await viewModel.save()
        #expect(try repository.fetch(id: id!)?.surfaceArea == 62.5)
        #expect(try repository.fetch(id: id!)?.monthlyRent == 1250)

        // Comma as decimal separator.
        viewModel.surfaceAreaText = "62,5"
        id = await viewModel.save()
        #expect(try repository.fetch(id: id!)?.surfaceArea == 62.5)
    }

    @Test("prefill does not overwrite fields the user edited by hand")
    func prefillRespectsManualEdits() async {
        let viewModel = makeViewModel(importService: MockURLImportService(draft: PropertyDraft(
            title: "Título del portal",
            monthlyRent: 1250,
            city: "Madrid",
            surfaceArea: 85,
            bedrooms: 3
        )))
        viewModel.urlText = "https://www.example.com/inmueble/123"
        // The user types while (or before) the fetch runs.
        viewModel.titleText = "Mi título editado"
        viewModel.surfaceAreaText = "70"

        await viewModel.analyzeURL()

        #expect(viewModel.titleText == "Mi título editado")
        #expect(viewModel.surfaceAreaText == "70")
        // Untouched fields are still prefilled.
        #expect(viewModel.cityText == "Madrid")
        #expect(viewModel.bedroomsText == "3")
    }

    @Test("surface prefill keeps decimal precision without rounding")
    func prefillKeepsSurfacePrecision() async {
        let viewModel = makeViewModel(importService: MockURLImportService(draft: PropertyDraft(
            title: "Piso",
            monthlyRent: 1000,
            city: "Madrid",
            surfaceArea: 78.5
        )))
        viewModel.urlText = "https://www.example.com/inmueble/123"

        await viewModel.analyzeURL()

        // Locale-independent round trip: whatever separator the formatted
        // text uses, it must parse back to the exact value.
        let parsed = try? Double(viewModel.surfaceAreaText, format: .number)
        #expect(parsed == 78.5)
    }

    @Test("analyze with invalid URL records an error and does not fetch")
    func analyzeInvalidURL() async {
        let viewModel = makeViewModel()
        viewModel.urlText = "not a url"

        await viewModel.analyzeURL()

        #expect(viewModel.errorMessage != nil)
        #expect(viewModel.titleText.isEmpty)
    }

    @Test("analyze failure keeps the form editable and records the hint")
    func analyzeFailureIsNonBlocking() async {
        let viewModel = makeViewModel(importService: MockURLImportService(
            error: NetworkError.server(statusCode: 403)
        ))
        viewModel.urlText = "https://www.example.com/inmueble/123"

        await viewModel.analyzeURL()

        #expect(viewModel.errorMessage != nil)
        #expect(viewModel.isAnalyzing == false)
    }

    @Test("auto-analysis after pasting a valid URL prefills the form")
    func autoAnalysisPrefillsSilently() async {
        let viewModel = makeViewModel(importService: MockURLImportService(draft: PropertyDraft(
            title: "Alquiler de piso en Romeo, Leopoldo, Las Fuentes, Zaragoza",
            monthlyRent: 1250,
            city: "Zaragoza",
            imageURL: URL(string: "https://img.example.com/foto.jpg")
        )))
        viewModel.analysisDebounce = .milliseconds(10)
        viewModel.urlText = "https://www.example.com/inmueble/123"

        viewModel.urlTextChanged()
        await viewModel.analysisTask?.value

        #expect(viewModel.titleText == "Alquiler de piso en Romeo, Leopoldo, Las Fuentes, Zaragoza")
        #expect(viewModel.cityText == "Zaragoza")
        #expect(viewModel.rentText == "1250")
        #expect(viewModel.imageURL == URL(string: "https://img.example.com/foto.jpg"))
        #expect(viewModel.errorMessage == nil)
    }

    @Test("auto-analysis failure surfaces the inline hint")
    func autoAnalysisFailureShowsHint() async {
        let viewModel = makeViewModel(importService: MockURLImportService(
            error: NetworkError.server(statusCode: 403)
        ))
        viewModel.analysisDebounce = .milliseconds(10)
        viewModel.urlText = "https://www.example.com/inmueble/123"

        viewModel.urlTextChanged()
        await viewModel.analysisTask?.value

        #expect(viewModel.errorMessage != nil)
        #expect(viewModel.titleText.isEmpty)
        #expect(viewModel.isAnalyzing == false)
    }

    @Test("auto-analysis is not scheduled for invalid text")
    func autoAnalysisSkipsInvalidText() async {
        let viewModel = makeViewModel()

        viewModel.urlTextChanged()

        #expect(viewModel.analysisTask == nil)
        #expect(viewModel.errorMessage == nil)
    }

    @Test("save requires title, city and rent")
    func saveValidatesRequiredFields() {
        let viewModel = makeViewModel()

        #expect(viewModel.canSave == false)

        viewModel.titleText = "Piso"
        #expect(viewModel.canSave == false)

        viewModel.cityText = "Madrid"
        #expect(viewModel.canSave == false)

        viewModel.rentText = "1250"
        #expect(viewModel.canSave == true)
    }

    @Test("save persists a urlImport property and returns its id")
    func savePersistsProperty() async throws {
        let repository = InMemoryPropertyRepository()
        let viewModel = makeViewModel(repository: repository)
        viewModel.urlText = "https://www.example.com/inmueble/123"
        viewModel.titleText = "Piso importado"
        viewModel.cityText = "Madrid"
        viewModel.rentText = "1250"

        let propertyID = await viewModel.save()

        #expect(propertyID != nil)
        let stored = try repository.fetchAll().first
        #expect(stored?.title == "Piso importado")
        #expect(stored?.source == .urlImport)
        #expect(stored?.monthlyRent == 1250)
        #expect(stored?.originalURL?.host == "www.example.com")
    }

    @Test("save rejects unparseable rent")
    func saveRejectsInvalidRent() async {
        let viewModel = makeViewModel()
        viewModel.titleText = "Piso"
        viewModel.cityText = "Madrid"
        viewModel.rentText = "not a number"

        #expect(viewModel.canSave == false)
        #expect(await viewModel.save() == nil)
    }

    @Test("save persists the fetched image URL")
    func savePersistsImageURL() async throws {
        let repository = InMemoryPropertyRepository()
        let viewModel = makeViewModel(repository: repository, importService: MockURLImportService(draft: PropertyDraft(
            title: "Piso con foto",
            imageURL: URL(string: "https://img.example.com/foto.jpg")
        )))
        viewModel.urlText = "https://www.example.com/inmueble/123"
        viewModel.cityText = "Madrid"
        viewModel.rentText = "1000"

        viewModel.urlTextChanged()
        await viewModel.analysisTask?.value
        let propertyID = await viewModel.save()

        #expect(propertyID != nil)
        #expect(try repository.fetch(id: propertyID!)?.imageURL == URL(string: "https://img.example.com/foto.jpg"))
    }

    // MARK: - AI enrichment (Phase 5)

    @Test("analysis enriches the draft with AI-detected features and saves them")
    func analysisEnrichesAndSavesFeatures() async throws {
        let repository = InMemoryPropertyRepository()
        var enriched = PropertyDraft(title: "Piso en Chamberí", monthlyRent: 1250, city: "Madrid")
        enriched.hasGarage = true
        enriched.allowsPets = false
        enriched.district = "Chamberí"
        enriched.bathrooms = 2
        let viewModel = makeViewModel(
            repository: repository,
            importService: MockURLImportService(draft: PropertyDraft(title: "Piso en Chamberí")),
            aiProvider: StubAIProvider(enrichedDraft: enriched)
        )
        viewModel.urlText = "https://www.example.com/inmueble/123"

        await viewModel.analyzeURL()

        #expect(viewModel.detectedFeatures.contains { $0.key == .garage && $0.value == true })
        #expect(viewModel.detectedFeatures.contains { $0.key == .longTerm } == false)

        let propertyID = await viewModel.save()
        let id = try #require(propertyID)
        let saved = try #require(try repository.fetch(id: id))
        #expect(saved.hasGarage == true)
        #expect(saved.allowsPets == false)
        #expect(saved.district == "Chamberí")
        #expect(saved.bathrooms == 2)
    }

    @Test("enrichment failure keeps the parsed draft and never blocks saving")
    func enrichmentFailureIsNonBlocking() async throws {
        let repository = InMemoryPropertyRepository()
        let viewModel = makeViewModel(
            repository: repository,
            importService: MockURLImportService(draft: PropertyDraft(
                title: "Piso", monthlyRent: 1000, city: "Madrid"
            )),
            aiProvider: StubAIProvider(error: AIProviderError.invalidResponse)
        )
        viewModel.urlText = "https://www.example.com/inmueble/123"

        await viewModel.analyzeURL()

        #expect(viewModel.detectedFeatures.isEmpty)
        #expect(viewModel.errorMessage == nil)
        #expect(await viewModel.save() != nil)
    }

    @Test("save stores the AI score and summary against saved preferences")
    func saveStoresAIAnalysis() async throws {
        let repository = InMemoryPropertyRepository()
        let preferencesRepository = InMemorySearchPreferencesRepository()
        try preferencesRepository.save(SearchPreferences(maxMonthlyRent: 1200))
        let viewModel = makeViewModel(
            repository: repository,
            aiProvider: StubAIProvider(analysis: AIAnalysis(score: 87, summary: "Encaja bien")),
            preferencesRepository: preferencesRepository
        )
        viewModel.titleText = "Piso"
        viewModel.cityText = "Madrid"
        viewModel.rentText = "1000"

        let propertyID = await viewModel.save()

        let id = try #require(propertyID)
        let saved = try #require(try repository.fetch(id: id))
        #expect(saved.score == 87)
        #expect(saved.aiSummary == "Encaja bien")
    }

    @Test("save with empty preferences stores no score")
    func saveWithoutPreferencesStoresNoScore() async throws {
        let repository = InMemoryPropertyRepository()
        let viewModel = makeViewModel(
            repository: repository,
            aiProvider: StubAIProvider(analysis: AIAnalysis(score: 87, summary: "Encaja bien"))
        )
        viewModel.titleText = "Piso"
        viewModel.cityText = "Madrid"
        viewModel.rentText = "1000"

        let propertyID = await viewModel.save()

        let id = try #require(propertyID)
        let saved = try #require(try repository.fetch(id: id))
        #expect(saved.score == nil)
        #expect(saved.aiSummary == nil)
    }

    @Test("save stores the deterministic score when the AI provider fails")
    func saveFallsBackToDeterministicScore() async throws {
        let repository = InMemoryPropertyRepository()
        let preferencesRepository = InMemorySearchPreferencesRepository()
        try preferencesRepository.save(SearchPreferences(maxMonthlyRent: 1200))
        let viewModel = makeViewModel(
            repository: repository,
            aiProvider: StubAIProvider(error: AIProviderError.invalidResponse),
            preferencesRepository: preferencesRepository
        )
        viewModel.titleText = "Piso"
        viewModel.cityText = "Madrid"
        viewModel.rentText = "1000"

        let propertyID = await viewModel.save()

        let id = try #require(propertyID)
        let saved = try #require(try repository.fetch(id: id))
        #expect(saved.score == 100) // rent met, only criterion
        #expect(saved.aiSummary == nil)
    }
}
