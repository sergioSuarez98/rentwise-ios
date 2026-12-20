import Foundation

/// View model for the URL import sheet: fetches best-effort metadata,
/// prefills the editable form and saves the new property.
///
/// Analysis runs automatically (debounced) when a valid URL is pasted, and
/// can also be triggered manually. A failed fetch never blocks saving: the
/// user keeps editing manually.
@MainActor
@Observable
final class ImportPropertyViewModel {
    var urlText = ""
    var titleText = ""
    var cityText = ""
    var rentText = ""
    var surfaceAreaText = ""
    var bedroomsText = ""
    private(set) var imageURL: URL?
    private(set) var isAnalyzing = false
    private(set) var errorMessage: String?

    /// Debounce before auto-analysis runs after the URL changes.
    /// Internal so tests can shorten it.
    var analysisDebounce: Duration = .milliseconds(600)
    private(set) var analysisTask: Task<Void, Never>?

    private let importService: any URLImportService
    private let repository: any PropertyRepository
    private let analytics: any AnalyticsService

    init(
        importService: any URLImportService,
        repository: any PropertyRepository,
        analytics: any AnalyticsService
    ) {
        self.importService = importService
        self.repository = repository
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

    /// Best-effort fetch of the listing metadata. On failure the error is
    /// surfaced inline and the user keeps editing manually.
    func analyzeURL() async {
        guard let url = validatedURL() else {
            errorMessage = String(localized: "import_error_invalidURL")
            return
        }
        isAnalyzing = true
        errorMessage = nil
        defer { isAnalyzing = false }
        do {
            let draft = try await importService.fetchDraft(from: url)
            if let title = draft.title {
                titleText = title
            }
            if let rent = draft.monthlyRent {
                rentText = rent.formatted(.number.grouping(.never).precision(.fractionLength(0)))
            }
            if let city = draft.city {
                cityText = city
            }
            if let surface = draft.surfaceArea {
                surfaceAreaText = surface.formatted(.number.grouping(.never).precision(.fractionLength(0)))
            }
            if let bedrooms = draft.bedrooms {
                bedroomsText = String(bedrooms)
            }
            imageURL = draft.imageURL
        } catch {
            RWLog.debug(RWLog.app, "URL import failed for \(url): \(error)")
            errorMessage = String(localized: "import_fetch_failed")
        }
    }

    /// Persists the property and returns its id, or nil on failure. The
    /// save button is disabled unless `canSave`, so this only guards
    /// against races.
    func save() -> UUID? {
        guard canSave else { return nil }
        let property = Property(
            title: titleText.trimmingCharacters(in: .whitespaces),
            monthlyRent: parseRent() ?? 0,
            city: cityText.trimmingCharacters(in: .whitespaces),
            surfaceArea: parseNumber(surfaceAreaText),
            bedrooms: Int(bedroomsText.trimmingCharacters(in: .whitespaces)).flatMap { $0 >= 0 ? $0 : nil },
            source: .urlImport,
            originalURL: validatedURL(),
            imageURL: imageURL
        )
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

    /// Locale-aware parse shared by rent and surface fields.
    private func parseNumber(_ text: String) -> Double? {
        try? Double(text, format: .number)
    }
}
