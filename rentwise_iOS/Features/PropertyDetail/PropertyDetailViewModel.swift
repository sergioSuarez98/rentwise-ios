import Foundation

/// View data for the property detail screen: a presentation projection of
/// `Property` with display-ready, localized strings.
struct PropertyDetailViewData: Hashable {
    struct Characteristic: Hashable {
        let label: String
        let value: String
    }

    /// One row of the preferences checklist: which criterion was evaluated
    /// and how the property fared. Rendered only when the user has saved
    /// preferences.
    struct MatchCheck: Hashable {
        let label: String
        let state: CriterionState
    }

    let title: String
    let priceText: String
    let locationText: String
    let characteristics: [Characteristic]
    let matchChecks: [MatchCheck]
    /// AI-written explanation of how the property fits the preferences.
    let aiSummary: String?
    let notes: String?
    let originalURL: URL?
    let imageURL: URL?
    let score: Int?
    let isFavorite: Bool
    let statusLabel: String
}

/// View model for the property detail screen. All mutations go through
/// use cases against the persisted state.
@MainActor
@Observable
final class PropertyDetailViewModel {
    enum LoadState: Equatable {
        case idle
        case loading
        case loaded
        case failed(String)
    }

    private(set) var state: LoadState = .idle
    private(set) var viewData: PropertyDetailViewData?

    private let propertyID: UUID
    private let repository: any PropertyRepository
    private let preferencesRepository: any SearchPreferencesRepository
    private let analytics: any AnalyticsService
    /// Domain snapshot kept in sync after each successful action.
    private var stored: Property?

    init(
        propertyID: UUID,
        repository: any PropertyRepository,
        preferencesRepository: any SearchPreferencesRepository,
        analytics: any AnalyticsService
    ) {
        self.propertyID = propertyID
        self.repository = repository
        self.preferencesRepository = preferencesRepository
        self.analytics = analytics
    }

    func load() {
        guard state == .idle else { return }
        state = .loading
        do {
            guard let property = try FetchPropertyUseCase(repository: repository).execute(id: propertyID) else {
                state = .failed(String(localized: "property_detail_notFound"))
                return
            }
            stored = property
            viewData = Self.makeViewData(property, preferencesRepository: preferencesRepository)
            state = .loaded
        } catch {
            RWLog.error(RWLog.app, "Failed to load property detail: \(error)")
            state = .failed(error.localizedDescription)
        }
    }

    func toggleFavorite() {
        guard var property = stored else { return }
        do {
            let newValue = try ToggleFavoriteUseCase(repository: repository).execute(property: property)
            analytics.track(AnalyticsEvent("property_favorite_toggled", parameters: [
                "is_favorite": newValue ? "yes" : "no"
            ]))
            property.isFavorite = newValue
            stored = property
            viewData = Self.makeViewData(property, preferencesRepository: preferencesRepository)
        } catch {
            RWLog.error(RWLog.app, "Failed to toggle favorite: \(error)")
            state = .failed(error.localizedDescription)
        }
    }

    func setStatus(_ status: PropertyStatus) {
        guard var property = stored else { return }
        do {
            try UpdatePropertyStatusUseCase(repository: repository).execute(id: propertyID, status: status)
            analytics.track(AnalyticsEvent("property_status_changed", parameters: [
                "status": status.rawValue
            ]))
            property.status = status
            stored = property
            viewData = Self.makeViewData(property, preferencesRepository: preferencesRepository)
        } catch {
            RWLog.error(RWLog.app, "Failed to update status: \(error)")
            state = .failed(error.localizedDescription)
        }
    }

    // MARK: - Mapping

    private static func makeViewData(
        _ property: Property,
        preferencesRepository: any SearchPreferencesRepository
    ) -> PropertyDetailViewData {
        let preferences = (try? LoadSearchPreferencesUseCase(repository: preferencesRepository).execute())
            ?? SearchPreferences()
        let match = MatchPropertiesUseCase().execute(properties: [property], preferences: preferences).first
        let checks = match?.checks.isEmpty == false ? match?.checks : nil
        // Consistent with the feed: the stored score is the AI score,
        // kept fresh against the current preferences by the feed's
        // rescoring; the deterministic fit is the fallback when the
        // property has not been scored yet.
        let score = property.score ?? match?.score
        let summary = property.aiSummary?.isEmpty == false ? property.aiSummary : nil

        return PropertyDetailViewData(
            title: property.title,
            priceText: property.monthlyRent
                .formatted(.currency(code: "EUR").precision(.fractionLength(0)))
                + String(localized: "card_price_perMonth"),
            locationText: property.locationDescription,
            characteristics: characteristics(for: property),
            matchChecks: checks?.map { check in
                PropertyDetailViewData.MatchCheck(
                    label: check.criterion.localizedName,
                    state: check.state
                )
            } ?? [],
            aiSummary: summary,
            notes: property.notes?.isEmpty == false ? property.notes : nil,
            originalURL: property.originalURL,
            imageURL: property.imageURL,
            score: score,
            isFavorite: property.isFavorite,
            statusLabel: localizedStatus(property.status)
        )
    }

    private static func characteristics(for property: Property) -> [PropertyDetailViewData.Characteristic] {
        var rows: [PropertyDetailViewData.Characteristic] = [
            .init(label: String(localized: "property_detail_type"), value: property.propertyType.localizedName)
        ]
        if let bedrooms = property.bedrooms {
            rows.append(.init(
                label: String(localized: "property_detail_bedrooms"),
                value: String(bedrooms)
            ))
        }
        if let bathrooms = property.bathrooms {
            rows.append(.init(
                label: String(localized: "property_detail_bathrooms"),
                value: String(bathrooms)
            ))
        }
        if let surface = property.surfaceArea {
            rows.append(.init(
                label: String(localized: "property_detail_surface"),
                value: surface.formatted(.number.precision(.fractionLength(0))) + " m²"
            ))
        }
        appendFeatureRows(for: property, into: &rows)
        rows.append(.init(
            label: String(localized: "preferences_field_pets"),
            value: localizedPets(property.allowsPets)
        ))
        return rows
    }

    /// One row per disclosed feature; undisclosed features are skipped here
    /// (the preferences checklist surfaces unknowns where they matter).
    private static func appendFeatureRows(
        for property: Property,
        into rows: inout [PropertyDetailViewData.Characteristic]
    ) {
        for key in FeatureRequirementKey.allCases {
            guard let value = property.value(for: key) else { continue }
            rows.append(.init(
                label: key.localizedName,
                value: value ? String(localized: "common_yes") : String(localized: "common_no")
            ))
        }
    }

    private static func localizedPets(_ allowsPets: Bool?) -> String {
        switch allowsPets {
        case .some(true): String(localized: "property_pets_allowed")
        case .some(false): String(localized: "property_pets_notAllowed")
        case .none: String(localized: "property_pets_unknown")
        }
    }

    static func localizedStatus(_ status: PropertyStatus) -> String {
        switch status {
        case .new: String(localized: "property_status_new")
        case .interesting: String(localized: "property_status_interesting")
        case .contacted: String(localized: "property_status_contacted")
        case .visitScheduled: String(localized: "property_status_visitScheduled")
        case .visited: String(localized: "property_status_visited")
        case .rejected: String(localized: "property_status_rejected")
        case .rented: String(localized: "property_status_rented")
        }
    }
}
