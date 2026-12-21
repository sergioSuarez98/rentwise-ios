import Foundation

/// Best-effort result of importing a listing from a URL. Every field is
/// optional: the fetch never "fails completely" — it returns whatever the
/// page exposed, and the user fills in the rest manually.
struct PropertyDraft: Hashable {
    var title: String?
    var monthlyRent: Double?
    var city: String?
    /// Surface in m², when the listing discloses it.
    var surfaceArea: Double?
    /// Number of bedrooms, when the listing discloses it.
    var bedrooms: Int?

    // MARK: AI-enriched fields (Phase 5)
    // Optional fields the deterministic HTML parser cannot reliably extract;
    // the AI provider fills them from the page text. Every value stays
    // tri-state (`nil` = unknown/undisclosed) so the match checklist keeps
    // rendering "sin información" instead of a wrong yes/no.

    var district: String?
    var bathrooms: Int?
    var propertyType: PropertyType?

    // MARK: Features (`nil` = unknown/undisclosed)

    var hasGarage: Bool?
    var hasTerrace: Bool?
    var hasAirConditioning: Bool?
    var hasElevator: Bool?
    var hasStorageRoom: Bool?
    var isFurnished: Bool?
    var isRenovated: Bool?
    var allowsPets: Bool?
    var isLongTermRental: Bool?

    /// Visible text of the listing page, used by the AI provider for
    /// enrichment. Transient (never persisted with the property).
    var pageText: String?

    var imageURL: URL?
    var originalURL: URL?

    init(
        title: String? = nil,
        monthlyRent: Double? = nil,
        city: String? = nil,
        surfaceArea: Double? = nil,
        bedrooms: Int? = nil,
        district: String? = nil,
        bathrooms: Int? = nil,
        propertyType: PropertyType? = nil,
        hasGarage: Bool? = nil,
        hasTerrace: Bool? = nil,
        hasAirConditioning: Bool? = nil,
        hasElevator: Bool? = nil,
        hasStorageRoom: Bool? = nil,
        isFurnished: Bool? = nil,
        isRenovated: Bool? = nil,
        allowsPets: Bool? = nil,
        isLongTermRental: Bool? = nil,
        pageText: String? = nil,
        imageURL: URL? = nil,
        originalURL: URL? = nil
    ) {
        self.title = title
        self.monthlyRent = monthlyRent
        self.city = city
        self.surfaceArea = surfaceArea
        self.bedrooms = bedrooms
        self.district = district
        self.bathrooms = bathrooms
        self.propertyType = propertyType
        self.hasGarage = hasGarage
        self.hasTerrace = hasTerrace
        self.hasAirConditioning = hasAirConditioning
        self.hasElevator = hasElevator
        self.hasStorageRoom = hasStorageRoom
        self.isFurnished = isFurnished
        self.isRenovated = isRenovated
        self.allowsPets = allowsPets
        self.isLongTermRental = isLongTermRental
        self.pageText = pageText
        self.imageURL = imageURL
        self.originalURL = originalURL
    }
}

extension PropertyDraft {
    /// The boolean feature value a criterion refers to.
    func value(for key: FeatureRequirementKey) -> Bool? {
        switch key {
        case .garage: hasGarage
        case .elevator: hasElevator
        case .storageRoom: hasStorageRoom
        case .airConditioning: hasAirConditioning
        case .terrace: hasTerrace
        case .furnished: isFurnished
        case .renovated: isRenovated
        case .longTerm: isLongTermRental
        }
    }

    /// Sets the boolean feature value a criterion refers to.
    mutating func setValue(_ value: Bool?, for key: FeatureRequirementKey) {
        switch key {
        case .garage: hasGarage = value
        case .elevator: hasElevator = value
        case .storageRoom: hasStorageRoom = value
        case .airConditioning: hasAirConditioning = value
        case .terrace: hasTerrace = value
        case .furnished: isFurnished = value
        case .renovated: isRenovated = value
        case .longTerm: isLongTermRental = value
        }
    }
}

/// Imports listing metadata from a public URL (single best-effort request,
/// no credentials, no aggressive scraping). Implementations live in the Data
/// layer; tests use a mock from `Support/Mocks`.
protocol URLImportService {
    func fetchDraft(from url: URL) async throws -> PropertyDraft
}
