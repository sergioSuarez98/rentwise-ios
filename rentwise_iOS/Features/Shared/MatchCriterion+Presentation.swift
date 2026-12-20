import Foundation

/// Presentation-side localization for match criteria, shared by the detail
/// checklist.
extension MatchCriterion {
    var localizedName: String {
        switch self {
        case .maxRent: String(localized: "match_criterion_maxRent", defaultValue: "Budget")
        case .minBedrooms: String(localized: "match_criterion_minBedrooms", defaultValue: "Bedrooms")
        case .minSurfaceArea: String(localized: "match_criterion_minSurfaceArea", defaultValue: "Surface")
        case .propertyType: String(localized: "match_criterion_propertyType", defaultValue: "Type")
        case .city: String(localized: "match_criterion_city", defaultValue: "City")
        case .district: String(localized: "match_criterion_district", defaultValue: "District")
        case .pets: String(localized: "match_criterion_pets", defaultValue: "Pets")
        case .feature(let key): key.localizedName
        }
    }
}
