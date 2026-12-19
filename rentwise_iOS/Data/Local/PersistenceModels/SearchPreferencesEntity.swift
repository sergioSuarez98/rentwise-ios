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
    var requiresGarage: Bool
    var requiresAirConditioning: Bool
    /// Tri-state stored as `String?` (SwiftData does not support optional
    /// `Bool` attributes): `nil` = indifferent, `"true"` = required.
    var petsRequiredRaw: String?
    var prefersTerrace: Bool
    var prefersLongTerm: Bool
    var additionalRequirements: String

    init(
        city: String,
        preferredDistricts: [String],
        maxMonthlyRent: Double?,
        minBedrooms: Int,
        minSurfaceArea: Double?,
        propertyTypesRaw: [String],
        requiresGarage: Bool,
        requiresAirConditioning: Bool,
        petsRequiredRaw: String?,
        prefersTerrace: Bool,
        prefersLongTerm: Bool,
        additionalRequirements: String
    ) {
        self.city = city
        self.preferredDistricts = preferredDistricts
        self.maxMonthlyRent = maxMonthlyRent
        self.minBedrooms = minBedrooms
        self.minSurfaceArea = minSurfaceArea
        self.propertyTypesRaw = propertyTypesRaw
        self.requiresGarage = requiresGarage
        self.requiresAirConditioning = requiresAirConditioning
        self.petsRequiredRaw = petsRequiredRaw
        self.prefersTerrace = prefersTerrace
        self.prefersLongTerm = prefersLongTerm
        self.additionalRequirements = additionalRequirements
    }
}
