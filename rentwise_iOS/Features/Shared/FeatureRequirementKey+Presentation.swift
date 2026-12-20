import Foundation

/// Presentation-side localization for the feature requirement keys, shared
/// by the preferences screen and the detail checklist.
extension FeatureRequirementKey {
    var localizedName: String {
        switch self {
        case .garage: String(localized: "preferences_feature_garage", defaultValue: "Garage")
        case .elevator: String(localized: "preferences_feature_elevator", defaultValue: "Elevator")
        case .storageRoom: String(localized: "preferences_feature_storageRoom", defaultValue: "Storage room")
        case .airConditioning: String(localized: "preferences_feature_airConditioning", defaultValue: "Air conditioning")
        case .terrace: String(localized: "preferences_feature_terrace", defaultValue: "Terrace")
        case .furnished: String(localized: "preferences_feature_furnished", defaultValue: "Furnished")
        case .renovated: String(localized: "preferences_feature_renovated", defaultValue: "Renovated")
        case .longTerm: String(localized: "preferences_feature_longTerm", defaultValue: "Long-term rental")
        }
    }
}
