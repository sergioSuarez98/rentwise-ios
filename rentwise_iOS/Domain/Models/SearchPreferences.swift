import Foundation

/// User's rental search criteria, expressed the way a person searches:
/// hard numbers (budget, size), a location, and per-feature requirements
/// that can be "imprescindible", "nice to have" or "don't care".
///
/// Required features gate the deterministic filter; nice-to-have features
/// only influence the score. The AI analysis (Phase 5) consumes the same
/// structure.
struct SearchPreferences: Hashable {
    var city: String
    var preferredDistricts: [String]
    /// Maximum acceptable monthly rent. `nil` means no limit.
    var maxMonthlyRent: Double?
    var minBedrooms: Int
    /// Minimum surface in m². `nil` means no minimum.
    var minSurfaceArea: Double?
    /// Accepted property types. Empty means any type.
    var propertyTypes: Set<PropertyType>
    /// Per-feature requirements. Missing keys mean "indifferent".
    var featureRequirements: [FeatureRequirementKey: FeatureRequirement]
    /// Pets requirement. `nil` means the user does not care.
    var petsRequired: Bool?
    /// Free-text requirements (e.g. "reformado, cerca del metro").
    /// The deterministic filter ignores it; the AI analysis reads it.
    var additionalRequirements: String

    init(
        city: String = "",
        preferredDistricts: [String] = [],
        maxMonthlyRent: Double? = nil,
        minBedrooms: Int = 0,
        minSurfaceArea: Double? = nil,
        propertyTypes: Set<PropertyType> = [],
        featureRequirements: [FeatureRequirementKey: FeatureRequirement] = [:],
        petsRequired: Bool? = nil,
        additionalRequirements: String = ""
    ) {
        self.city = city
        self.preferredDistricts = preferredDistricts
        self.maxMonthlyRent = maxMonthlyRent
        self.minBedrooms = minBedrooms
        self.minSurfaceArea = minSurfaceArea
        self.propertyTypes = propertyTypes
        self.featureRequirements = featureRequirements
        self.petsRequired = petsRequired
        self.additionalRequirements = additionalRequirements
    }

    /// The requirement expressed for a feature; `nil`-safe lookup.
    func requirement(for key: FeatureRequirementKey) -> FeatureRequirement {
        featureRequirements[key] ?? .indifferent
    }

    /// Whether the preferences hold enough information to be useful.
    var isEmpty: Bool {
        city.isEmpty
            && preferredDistricts.isEmpty
            && maxMonthlyRent == nil
            && minBedrooms == 0
            && minSurfaceArea == nil
            && propertyTypes.isEmpty
            && featureRequirements.values.allSatisfy { $0 == .indifferent }
            && petsRequired == nil
            && additionalRequirements.isEmpty
    }

    /// Whether at least one criterion is expressed (used to decide whether
    /// the feed shows the "adjusted" view and the detail shows the
    /// preferences checklist).
    var hasAnyCriterion: Bool {
        !isEmpty
    }
}
