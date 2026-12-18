import Foundation

/// User's rental search criteria. Mandatory requirements and nice-to-have
/// preferences are deliberately separated: mandatory requirements gate the
/// deterministic filter; preferences only influence scoring.
struct SearchPreferences: Hashable {
    var city: String
    var preferredDistricts: [String]
    /// Maximum acceptable monthly rent. `nil` means no limit.
    var maxMonthlyRent: Double?
    var minBedrooms: Int
    /// Minimum surface in m². `nil` means no minimum.
    var minSurfaceArea: Double?
    var propertyTypes: Set<PropertyType>

    // MARK: Mandatory requirements (must-have)

    var requiresGarage: Bool
    var requiresAirConditioning: Bool
    /// Pets requirement. `nil` means the user does not care.
    var petsRequired: Bool?

    // MARK: Nice-to-have preferences

    var prefersTerrace: Bool
    var prefersLongTerm: Bool
    var additionalRequirements: String

    init(
        city: String = "",
        preferredDistricts: [String] = [],
        maxMonthlyRent: Double? = nil,
        minBedrooms: Int = 0,
        minSurfaceArea: Double? = nil,
        propertyTypes: Set<PropertyType> = [],
        requiresGarage: Bool = false,
        requiresAirConditioning: Bool = false,
        petsRequired: Bool? = nil,
        prefersTerrace: Bool = false,
        prefersLongTerm: Bool = false,
        additionalRequirements: String = ""
    ) {
        self.city = city
        self.preferredDistricts = preferredDistricts
        self.maxMonthlyRent = maxMonthlyRent
        self.minBedrooms = minBedrooms
        self.minSurfaceArea = minSurfaceArea
        self.propertyTypes = propertyTypes
        self.requiresGarage = requiresGarage
        self.requiresAirConditioning = requiresAirConditioning
        self.petsRequired = petsRequired
        self.prefersTerrace = prefersTerrace
        self.prefersLongTerm = prefersLongTerm
        self.additionalRequirements = additionalRequirements
    }

    /// Whether the preferences hold enough information to be useful.
    var isEmpty: Bool {
        city.isEmpty
            && preferredDistricts.isEmpty
            && maxMonthlyRent == nil
            && minBedrooms == 0
            && minSurfaceArea == nil
            && propertyTypes.isEmpty
            && !requiresGarage
            && !requiresAirConditioning
            && petsRequired == nil
            && !prefersTerrace
            && !prefersLongTerm
            && additionalRequirements.isEmpty
    }
}
