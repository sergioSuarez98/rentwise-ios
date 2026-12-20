import Foundation

/// Type of rental property.
enum PropertyType: String, Codable, CaseIterable, Hashable {
    case apartment
    case house
    case studio
    case penthouse
}

/// Where a property came from. The original listing URL is always preserved
/// as the source reference.
enum PropertySource: String, Codable, Hashable {
    case manual
    case urlImport
    case shareSheet
    case demoDataset
}

/// Lifecycle status of a property in the user's tracking pipeline.
enum PropertyStatus: String, Codable, CaseIterable, Hashable {
    case new
    case interesting
    case contacted
    case visitScheduled
    case visited
    case rejected
    case rented
}

/// A rental property. Pure domain model: no persistence, networking or
/// UI concerns.
struct Property: Identifiable, Hashable {
    let id: UUID
    var title: String
    /// Monthly rent in euros.
    var monthlyRent: Double
    var city: String
    var district: String?
    var address: String?
    /// Surface in square meters.
    var surfaceArea: Double?
    var bedrooms: Int?
    var bathrooms: Int?
    var propertyType: PropertyType

    // MARK: Features (`nil` = unknown/undisclosed — e.g. not parsed from
    // the listing. The deterministic filter treats unknown leniently: only
    // a known `false` can fail a requirement.)

    var hasGarage: Bool?
    var hasTerrace: Bool?
    var hasAirConditioning: Bool?
    var hasElevator: Bool?
    var hasStorageRoom: Bool?
    /// Whether the property comes furnished.
    var isFurnished: Bool?
    /// Whether the property is renovated / recently refurbished.
    var isRenovated: Bool?
    /// `nil` means unknown/undisclosed.
    var allowsPets: Bool?
    var isLongTermRental: Bool?

    var source: PropertySource
    /// Original listing URL (e.g. Idealista), when the property was imported.
    var originalURL: URL?
    var imageURL: URL?
    var notes: String?
    var isFavorite: Bool
    var status: PropertyStatus
    /// Compatibility score (0–100) against the user's preferences, assigned
    /// by the AI analysis. `nil` = not scored yet.
    var score: Int?
    /// Brief AI-written explanation of how the property fits the
    /// preferences. `nil` = not analyzed yet.
    var aiSummary: String?
    let createdAt: Date
    var updatedAt: Date

    init(
        id: UUID = UUID(),
        title: String,
        monthlyRent: Double,
        city: String,
        district: String? = nil,
        address: String? = nil,
        surfaceArea: Double? = nil,
        bedrooms: Int? = nil,
        bathrooms: Int? = nil,
        propertyType: PropertyType = .apartment,
        hasGarage: Bool? = nil,
        hasTerrace: Bool? = nil,
        hasAirConditioning: Bool? = nil,
        hasElevator: Bool? = nil,
        hasStorageRoom: Bool? = nil,
        isFurnished: Bool? = nil,
        isRenovated: Bool? = nil,
        allowsPets: Bool? = nil,
        isLongTermRental: Bool? = nil,
        source: PropertySource = .manual,
        originalURL: URL? = nil,
        imageURL: URL? = nil,
        notes: String? = nil,
        isFavorite: Bool = false,
        status: PropertyStatus = .new,
        score: Int? = nil,
        aiSummary: String? = nil,
        createdAt: Date = .now,
        updatedAt: Date = .now
    ) {
        self.id = id
        self.title = title
        self.monthlyRent = monthlyRent
        self.city = city
        self.district = district
        self.address = address
        self.surfaceArea = surfaceArea
        self.bedrooms = bedrooms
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
        self.source = source
        self.originalURL = originalURL
        self.imageURL = imageURL
        self.notes = notes
        self.isFavorite = isFavorite
        self.status = status
        self.score = score
        self.aiSummary = aiSummary
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    /// Human-readable location, e.g. "Chamberí, Madrid".
    var locationDescription: String {
        [district, city].compactMap(\.self).joined(separator: ", ")
    }
}
