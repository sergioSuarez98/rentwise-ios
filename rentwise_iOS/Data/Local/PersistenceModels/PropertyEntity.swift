import Foundation
import SwiftData

/// SwiftData entity for `Property`. Persistence-only concerns live here;
/// conversion to/from the domain model happens in `PropertyMapper`.
@Model
final class PropertyEntity {
    @Attribute(.unique) var id: UUID
    var title: String
    var monthlyRent: Double
    var city: String
    var district: String?
    var address: String?
    var surfaceArea: Double?
    var bedrooms: Int?
    var bathrooms: Int?
    var propertyTypeRaw: String
    var hasGarage: Bool
    var hasTerrace: Bool
    var hasAirConditioning: Bool
    /// Tri-state stored as `String?` (SwiftData does not support optional
    /// `Bool` attributes): `nil` = unknown, `"true"`/`"false"` = disclosed.
    var allowsPetsRaw: String?
    var isLongTermRental: Bool
    var sourceRaw: String
    var originalURLString: String?
    var imageURLString: String?
    var notes: String?
    var isFavorite: Bool
    var statusRaw: String
    /// Compatibility score (0–100), `nil` = not scored yet.
    var score: Int?
    var createdAt: Date
    var updatedAt: Date

    init(
        id: UUID,
        title: String,
        monthlyRent: Double,
        city: String,
        district: String?,
        address: String?,
        surfaceArea: Double?,
        bedrooms: Int?,
        bathrooms: Int?,
        propertyTypeRaw: String,
        hasGarage: Bool,
        hasTerrace: Bool,
        hasAirConditioning: Bool,
        allowsPetsRaw: String?,
        isLongTermRental: Bool,
        sourceRaw: String,
        originalURLString: String?,
        imageURLString: String?,
        notes: String?,
        isFavorite: Bool,
        statusRaw: String,
        score: Int?,
        createdAt: Date,
        updatedAt: Date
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
        self.propertyTypeRaw = propertyTypeRaw
        self.hasGarage = hasGarage
        self.hasTerrace = hasTerrace
        self.hasAirConditioning = hasAirConditioning
        self.allowsPetsRaw = allowsPetsRaw
        self.isLongTermRental = isLongTermRental
        self.sourceRaw = sourceRaw
        self.originalURLString = originalURLString
        self.imageURLString = imageURLString
        self.notes = notes
        self.isFavorite = isFavorite
        self.statusRaw = statusRaw
        self.score = score
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}
