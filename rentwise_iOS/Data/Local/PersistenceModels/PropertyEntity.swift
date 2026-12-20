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
    /// Feature tri-states stored as `String?` (SwiftData does not support
    /// optional `Bool` attributes): `nil` = unknown/undisclosed,
    /// `"true"`/`"false"` = disclosed.
    var hasGarageRaw: String?
    var hasTerraceRaw: String?
    var hasAirConditioningRaw: String?
    var hasElevatorRaw: String?
    var hasStorageRoomRaw: String?
    var isFurnishedRaw: String?
    var isRenovatedRaw: String?
    var allowsPetsRaw: String?
    var isLongTermRentalRaw: String?
    var sourceRaw: String
    var originalURLString: String?
    var imageURLString: String?
    var notes: String?
    var isFavorite: Bool
    var statusRaw: String
    /// Compatibility score (0–100), `nil` = not scored yet.
    var score: Int?
    /// Brief AI-written fit explanation, `nil` = not analyzed yet.
    var aiSummary: String?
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
        hasGarageRaw: String?,
        hasTerraceRaw: String?,
        hasAirConditioningRaw: String?,
        hasElevatorRaw: String?,
        hasStorageRoomRaw: String?,
        isFurnishedRaw: String?,
        isRenovatedRaw: String?,
        allowsPetsRaw: String?,
        isLongTermRentalRaw: String?,
        sourceRaw: String,
        originalURLString: String?,
        imageURLString: String?,
        notes: String?,
        isFavorite: Bool,
        statusRaw: String,
        score: Int?,
        aiSummary: String?,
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
        self.hasGarageRaw = hasGarageRaw
        self.hasTerraceRaw = hasTerraceRaw
        self.hasAirConditioningRaw = hasAirConditioningRaw
        self.hasElevatorRaw = hasElevatorRaw
        self.hasStorageRoomRaw = hasStorageRoomRaw
        self.isFurnishedRaw = isFurnishedRaw
        self.isRenovatedRaw = isRenovatedRaw
        self.allowsPetsRaw = allowsPetsRaw
        self.isLongTermRentalRaw = isLongTermRentalRaw
        self.sourceRaw = sourceRaw
        self.originalURLString = originalURLString
        self.imageURLString = imageURLString
        self.notes = notes
        self.isFavorite = isFavorite
        self.statusRaw = statusRaw
        self.score = score
        self.aiSummary = aiSummary
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}
