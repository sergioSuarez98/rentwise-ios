import Testing
import Foundation
@testable import rentwise_iOS

@MainActor
struct ImportPropertyViewModelTests {
    private func makeViewModel(
        repository: InMemoryPropertyRepository = InMemoryPropertyRepository(),
        importService: any URLImportService = MockURLImportService()
    ) -> ImportPropertyViewModel {
        ImportPropertyViewModel(
            importService: importService,
            repository: repository,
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
    func savePersistsSurfaceAndBedrooms() throws {
        let repository = InMemoryPropertyRepository()
        let viewModel = makeViewModel(repository: repository)
        viewModel.titleText = "Piso"
        viewModel.cityText = "Madrid"
        viewModel.rentText = "1000"
        viewModel.surfaceAreaText = "62"
        viewModel.bedroomsText = "2"

        let id = viewModel.save()

        let saved = try repository.fetch(id: id!)
        #expect(saved?.surfaceArea == 62)
        #expect(saved?.bedrooms == 2)
    }

    @Test("parse accepts both decimal separators and Spanish thousands regardless of locale")
    func parseIsLocaleTolerant() throws {
        let repository = InMemoryPropertyRepository()
        let viewModel = makeViewModel(repository: repository)
        viewModel.titleText = "Piso"
        viewModel.cityText = "Madrid"

        // Dot as decimal separator (es-locale devices typing "62.5").
        viewModel.rentText = "1.250"
        viewModel.surfaceAreaText = "62.5"
        var id = viewModel.save()
        #expect(try repository.fetch(id: id!)?.surfaceArea == 62.5)
        #expect(try repository.fetch(id: id!)?.monthlyRent == 1250)

        // Comma as decimal separator.
        viewModel.surfaceAreaText = "62,5"
        id = viewModel.save()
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
    func savePersistsProperty() throws {
        let repository = InMemoryPropertyRepository()
        let viewModel = makeViewModel(repository: repository)
        viewModel.urlText = "https://www.example.com/inmueble/123"
        viewModel.titleText = "Piso importado"
        viewModel.cityText = "Madrid"
        viewModel.rentText = "1250"

        let propertyID = viewModel.save()

        #expect(propertyID != nil)
        let stored = try repository.fetchAll().first
        #expect(stored?.title == "Piso importado")
        #expect(stored?.source == .urlImport)
        #expect(stored?.monthlyRent == 1250)
        #expect(stored?.originalURL?.host == "www.example.com")
    }

    @Test("save rejects unparseable rent")
    func saveRejectsInvalidRent() {
        let viewModel = makeViewModel()
        viewModel.titleText = "Piso"
        viewModel.cityText = "Madrid"
        viewModel.rentText = "not a number"

        #expect(viewModel.canSave == false)
        #expect(viewModel.save() == nil)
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
        let propertyID = viewModel.save()

        #expect(propertyID != nil)
        #expect(try repository.fetch(id: propertyID!)?.imageURL == URL(string: "https://img.example.com/foto.jpg"))
    }
}
