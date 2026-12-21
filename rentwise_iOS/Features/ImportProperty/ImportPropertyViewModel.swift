import Foundation

/// View model for the URL import sheet: fetches best-effort metadata,
/// enriches it through the AI provider, prefills the editable form and
/// saves the new property.
///
/// Analysis runs automatically (debounced) when a valid URL is pasted, and
/// can also be triggered manually. A failed fetch never blocks saving: the
/// user keeps editing manually.
@MainActor
@Observable
final class ImportPropertyViewModel {
    /// Form fields whose prefill must not overwrite user input (F002).
    private enum Field { case title, city, rent, surfaceArea, bedrooms }

    var urlText = ""
    /// Prefill never overwrites a field the user has edited by hand.
    var titleText = "" {
        didSet { recordEdit(.title, oldValue: oldValue, newValue: titleText) }
    }
    var cityText = "" {
        didSet { recordEdit(.city, oldValue: oldValue, newValue: cityText) }
    }
    var rentText = "" {
        didSet { recordEdit(.rent, oldValue: oldValue, newValue: rentText) }
    }
    var surfaceAreaText = "" {
        didSet { recordEdit(.surfaceArea, oldValue: oldValue, newValue: surfaceAreaText) }
    }
    var bedroomsText = "" {
        didSet { recordEdit(.bedrooms, oldValue: oldValue, newValue: bedroomsText) }
    }
    /// Fields the user typed into; prefill skips them.
    private var userEditedFields: Set<Field> = []
    /// Suppresses edit tracking while prefill writes the fields.
    private var isApplyingDraft = false
    private(set) var imageURL: URL?
    private(set) var isAnalyzing = false
    /// `true` while the save (which includes the AI analysis) is running.
    private(set) var isSaving = false
    private(set) var errorMessage: String?

    /// The enriched draft from the last successful analysis. Its AI-detected
    /// fields (features, pets, district…) have no form fields; they are
    /// persisted as-is on save and surfaced in the feature list.
    private(set) var analyzedDraft: PropertyDraft?

    /// Features detected by the AI enrichment, in stable display order.
    /// Only disclosed values are listed; unknowns stay out of the form and
    /// render as "sin información" in the detail checklist.
    private(set) var detectedFeatures: [(key: FeatureRequirementKey, value: Bool)] = []

    /// Debounce before auto-analysis runs after the URL changes.
    /// Internal so tests can shorten it.
    var analysisDebounce: Duration = .milliseconds(600)
    private(set) var analysisTask: Task<Void, Never>?

    private let importService: any URLImportService
    private let aiProvider: any AIProvider
    private let repository: any PropertyRepository
    private let preferencesRepository: any SearchPreferencesRepository
    private let analytics: any AnalyticsService

    init(
        importService: any URLImportService,
        aiProvider: any AIProvider,
        repository: any PropertyRepository,
        preferencesRepository: any SearchPreferencesRepository,
        analytics: any AnalyticsService
    ) {
        self.importService = importService
        self.aiProvider = aiProvider
        self.repository = repository
        self.preferencesRepository = preferencesRepository
        self.analytics = analytics
    }

    /// Whether the form has the minimum data to save.
    var canSave: Bool {
        !titleText.trimmingCharacters(in: .whitespaces).isEmpty
            && !cityText.trimmingCharacters(in: .whitespaces).isEmpty
            && parseRent() != nil
    }

    /// Called when the pasted URL changes: schedules a best-effort
    /// auto-analysis so the user does not have to press "Fetch data".
    /// Failures surface the same inline hint as the manual action: a
    /// silent failure reads as a dead screen.
    func urlTextChanged() {
        analysisTask?.cancel()
        guard validatedURL() != nil else { return }
        let debounce = analysisDebounce
        analysisTask = Task { [weak self] in
            try? await Task.sleep(for: debounce)
            guard !Task.isCancelled else { return }
            await self?.analyzeURL()
        }
    }

    /// Best-effort fetch of the listing metadata plus AI enrichment. On
    /// failure the error is surfaced inline and the user keeps editing
    /// manually.
    func analyzeURL() async {
        guard let url = validatedURL() else {
            errorMessage = String(localized: "import_error_invalidURL")
            return
        }
        isAnalyzing = true
        errorMessage = nil
        detectedFeatures = []
        defer { isAnalyzing = false }
        do {
            let draft = try await importService.fetchDraft(from: url)
            let enriched = await enrich(draft)
            applyDraft(enriched)
        } catch {
            RWLog.debug(RWLog.app, "URL import failed for \(url): \(error)")
            errorMessage = String(localized: "import_fetch_failed")
        }
    }

    /// Persists the property and returns its id, or nil on failure. The
    /// save button is disabled unless `canSave`, so this only guards
    /// against races.
    ///
    /// Before saving, the property is analyzed against the user's
    /// preferences (score + AI summary). A failed analysis never blocks the
    /// save: the property lands with the deterministic score and no summary.
    func save() async -> UUID? {
        guard canSave, !isSaving else { return nil }
        isSaving = true
        defer { isSaving = false }

        var property = Property(
            title: titleText.trimmingCharacters(in: .whitespaces),
            monthlyRent: parseRent() ?? 0,
            city: cityText.trimmingCharacters(in: .whitespaces),
            district: analyzedDraft?.district,
            surfaceArea: parseNumber(surfaceAreaText),
            bedrooms: Int(bedroomsText.trimmingCharacters(in: .whitespaces)).flatMap { $0 >= 0 ? $0 : nil },
            bathrooms: analyzedDraft?.bathrooms,
            propertyType: analyzedDraft?.propertyType ?? .apartment,
            hasGarage: analyzedDraft?.hasGarage,
            hasTerrace: analyzedDraft?.hasTerrace,
            hasAirConditioning: analyzedDraft?.hasAirConditioning,
            hasElevator: analyzedDraft?.hasElevator,
            hasStorageRoom: analyzedDraft?.hasStorageRoom,
            isFurnished: analyzedDraft?.isFurnished,
            isRenovated: analyzedDraft?.isRenovated,
            allowsPets: analyzedDraft?.allowsPets,
            isLongTermRental: analyzedDraft?.isLongTermRental,
            source: .urlImport,
            originalURL: validatedURL(),
            imageURL: imageURL
        )

        let preferences = (try? LoadSearchPreferencesUseCase(repository: preferencesRepository).execute())
            ?? SearchPreferences()
        if let analysis = await AnalyzePropertyUseCase(provider: aiProvider)
            .execute(property: property, preferences: preferences) {
            property.score = analysis.score
            property.aiSummary = analysis.summary
        }

        do {
            try SavePropertyUseCase(repository: repository).execute(property)
            analytics.track(AnalyticsEvent("property_imported", parameters: [
                "source": PropertySource.urlImport.rawValue
            ]))
            return property.id
        } catch {
            RWLog.error(RWLog.app, "Failed to save imported property: \(error)")
            errorMessage = error.localizedDescription
            return nil
        }
    }

    // MARK: - Private

    /// Runs the AI enrichment over the fetched draft. Best-effort: on
    /// provider failure the parsed draft is used as-is (the user keeps the
    /// deterministic fields and can fill the rest manually).
    private func enrich(_ draft: PropertyDraft) async -> PropertyDraft {
        do {
            let enriched = try await aiProvider.enrich(draft, pageText: draft.pageText)
            recordDetectedFeatures(from: enriched)
            return enriched
        } catch {
            RWLog.debug(RWLog.ai, "AI enrichment failed, using the parsed draft as-is: \(error)")
            return draft
        }
    }

    private func recordDetectedFeatures(from draft: PropertyDraft) {
        detectedFeatures = FeatureRequirementKey.allCases.compactMap { key in
            guard let value = draft.value(for: key) else { return nil }
            return (key, value)
        }
    }

    /// Applies a fetched draft to the form without clobbering fields the
    /// user has already edited by hand (F002).
    private func applyDraft(_ draft: PropertyDraft) {
        isApplyingDraft = true
        defer { isApplyingDraft = false }
        if draft.title != nil && !userEditedFields.contains(.title) {
            titleText = draft.title ?? ""
        }
        if let rent = draft.monthlyRent, !userEditedFields.contains(.rent) {
            rentText = rent.formatted(.number.grouping(.never).precision(.fractionLength(0)))
        }
        if draft.city != nil && !userEditedFields.contains(.city) {
            cityText = draft.city ?? ""
        }
        if let surface = draft.surfaceArea, !userEditedFields.contains(.surfaceArea) {
            // Full precision, no rounding: the saved value must match the
            // listing (F003).
            surfaceAreaText = surface.formatted(.number.grouping(.never).precision(.fractionLength(0...)))
        }
        if let bedrooms = draft.bedrooms, !userEditedFields.contains(.bedrooms) {
            bedroomsText = String(bedrooms)
        }
        imageURL = draft.imageURL
        analyzedDraft = draft
    }

    private func recordEdit(_ field: Field, oldValue: String, newValue: String) {
        guard !isApplyingDraft, oldValue != newValue else { return }
        userEditedFields.insert(field)
    }

    private func validatedURL() -> URL? {
        let trimmed = urlText.trimmingCharacters(in: .whitespaces)
        guard let url = URL(string: trimmed),
              let scheme = url.scheme?.lowercased(),
              scheme == "http" || scheme == "https",
              url.host() != nil else {
            return nil
        }
        return url
    }

    private func parseRent() -> Double? {
        parseNumber(rentText)
    }

    /// Locale-tolerant parse shared by rent and surface fields (F001):
    /// accepts "," and "." as decimal separators and Spanish thousands
    /// ("1.234" → 1234) regardless of the device locale.
    private func parseNumber(_ text: String) -> Double? {
        var value = text.trimmingCharacters(in: .whitespaces)
        guard value.contains(where: \.isNumber) else { return nil }
        if value.contains(",") {
            // Spanish style: "1.234,56" — dots are thousands separators.
            value = value.replacing(".", with: "").replacing(",", with: ".")
        } else if value.range(of: #"^\d{1,3}(\.\d{3})+$"#, options: .regularExpression) != nil {
            // Dot-only with 3-digit groups: "1.234" is thousands, not a decimal.
            value = value.replacing(".", with: "")
        }
        return Double(value)
    }
}
