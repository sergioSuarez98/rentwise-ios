import Foundation
import SwiftData

/// SwiftData entity for `SearchPreferences`. Single-row entity: the app
/// keeps one set of preferences.
@Model
final class SearchPreferencesEntity {
    var city: String
    var preferredDistricts: [String]
    var maxMonthlyRent: Double?
    var minBedrooms: Int
    var minSurfaceArea: Double?
    var propertyTypesRaw: [String]
    /// Per-feature requirements as `featureKey.rawValue -> requirement.rawValue`.
    /// Missing keys mean "indifferent".
    var featureRequirementsRaw: [String: String]
    /// Tri-state stored as `String?` (SwiftData does not support optional
    /// `Bool` attributes): `nil` = indifferent, `"true"` = required.
    var petsRequiredRaw: String?
    var additionalRequirements: String

    init(
        city: String,
        preferredDistricts: [String],
        maxMonthlyRent: Double?,
        minBedrooms: Int,
        minSurfaceArea: Double?,
        propertyTypesRaw: [String],
        featureRequirementsRaw: [String: String],
        petsRequiredRaw: String?,
        additionalRequirements: String
    ) {
        self.city = city
        self.preferredDistricts = preferredDistricts
        self.maxMonthlyRent = maxMonthlyRent
        self.minBedrooms = minBedrooms
        self.minSurfaceArea = minSurfaceArea
        self.propertyTypesRaw = propertyTypesRaw
        self.featureRequirementsRaw = featureRequirementsRaw
        self.petsRequiredRaw = petsRequiredRaw
        self.additionalRequirements = additionalRequirements
    }
}
