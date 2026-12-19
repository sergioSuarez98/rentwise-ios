import Foundation

/// View data for the property detail screen: a presentation projection of
/// `Property` with display-ready, localized strings.
struct PropertyDetailViewData: Hashable {
    struct Characteristic: Hashable {
        let label: String
        let value: String
    }

    let title: String
    let priceText: String
    let locationText: String
    let characteristics: [Characteristic]
    let notes: String?
    let originalURL: URL?
    let imageURL: URL?
    let score: Int?
    let isFavorite: Bool
    let statusLabel: String
    let statusIsInteractive: Bool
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
    private let analytics: any AnalyticsService
    /// Domain snapshot kept in sync after each successful action.
    private var stored: Property?

    init(
        propertyID: UUID,
        repository: any PropertyRepository,
        analytics: any AnalyticsService
    ) {
        self.propertyID = propertyID
        self.repository = repository
        self.analytics = analytics
    }

    func load() {
        guard state == .idle else { return }
        state = .loading
        do {
            guard let property = try FetchPropertyUseCase(repository: repository).execute(id: propertyID) else {
                state = .failed(String(localized: "property.detail.notFound"))
                return
            }
            stored = property
            viewData = Self.makeViewData(property)
            state = .loaded
        } catch {
            RWLog.error(RWLog.app, "Failed to load property detail: \(error)")
            state = .failed(error.localizedDescription)
        }
    }

    func toggleFavorite() {
        guard let property = stored else { return }
        do {
            let newValue = try ToggleFavoriteUseCase(repository: repository).execute(property: property)
            analytics.track(AnalyticsEvent("property_favorite_toggled", parameters: [
                "is_favorite": newValue ? "yes" : "no"
            ]))
            stored?.isFavorite = newValue
            viewData = Self.makeViewData(stored!)
        } catch {
            RWLog.error(RWLog.app, "Failed to toggle favorite: \(error)")
            state = .failed(error.localizedDescription)
        }
    }

    func setStatus(_ status: PropertyStatus) {
        guard stored != nil else { return }
        do {
            try UpdatePropertyStatusUseCase(repository: repository).execute(id: propertyID, status: status)
            analytics.track(AnalyticsEvent("property_status_changed", parameters: [
                "status": status.rawValue
            ]))
            stored?.status = status
            viewData = Self.makeViewData(stored!)
        } catch {
            RWLog.error(RWLog.app, "Failed to update status: \(error)")
            state = .failed(error.localizedDescription)
        }
    }

    // MARK: - Mapping

    private static func makeViewData(_ property: Property) -> PropertyDetailViewData {
        PropertyDetailViewData(
            title: property.title,
            priceText: property.monthlyRent
                .formatted(.currency(code: "EUR").precision(.fractionLength(0)))
                + String(localized: "card.price.perMonth"),
            locationText: property.locationDescription,
            characteristics: characteristics(for: property),
            notes: property.notes?.isEmpty == false ? property.notes : nil,
            originalURL: property.originalURL,
            imageURL: property.imageURL,
            score: property.score,
            isFavorite: property.isFavorite,
            statusLabel: localizedStatus(property.status),
            statusIsInteractive: true
        )
    }

    private static func characteristics(for property: Property) -> [PropertyDetailViewData.Characteristic] {
        var rows: [PropertyDetailViewData.Characteristic] = [
            .init(label: String(localized: "property.detail.type"), value: property.propertyType.localizedName)
        ]
        if let bedrooms = property.bedrooms {
            rows.append(.init(
                label: String(localized: "property.detail.bedrooms"),
                value: String(bedrooms)
            ))
        }
        if let bathrooms = property.bathrooms {
            rows.append(.init(
                label: String(localized: "property.detail.bathrooms"),
                value: String(bathrooms)
            ))
        }
        if let surface = property.surfaceArea {
            rows.append(.init(
                label: String(localized: "property.detail.surface"),
                value: surface.formatted(.number.precision(.fractionLength(0))) + " m²"
            ))
        }
        rows.append(.init(
            label: String(localized: "preferences.field.garage"),
            value: property.hasGarage ? String(localized: "common.yes") : String(localized: "common.no")
        ))
        rows.append(.init(
            label: String(localized: "preferences.field.airConditioning"),
            value: property.hasAirConditioning ? String(localized: "common.yes") : String(localized: "common.no")
        ))
        rows.append(.init(
            label: String(localized: "preferences.field.terrace"),
            value: property.hasTerrace ? String(localized: "common.yes") : String(localized: "common.no")
        ))
        rows.append(.init(
            label: String(localized: "preferences.field.pets"),
            value: localizedPets(property.allowsPets)
        ))
        rows.append(.init(
            label: String(localized: "preferences.field.longTerm"),
            value: property.isLongTermRental ? String(localized: "common.yes") : String(localized: "common.no")
        ))
        return rows
    }

    private static func localizedPets(_ allowsPets: Bool?) -> String {
        switch allowsPets {
        case .some(true): String(localized: "property.pets.allowed")
        case .some(false): String(localized: "property.pets.notAllowed")
        case .none: String(localized: "property.pets.unknown")
        }
    }

    static func localizedStatus(_ status: PropertyStatus) -> String {
        switch status {
        case .new: String(localized: "property.status.new")
        case .interesting: String(localized: "property.status.interesting")
        case .contacted: String(localized: "property.status.contacted")
        case .visitScheduled: String(localized: "property.status.visitScheduled")
        case .visited: String(localized: "property.status.visited")
        case .rejected: String(localized: "property.status.rejected")
        case .rented: String(localized: "property.status.rented")
        }
    }
}
