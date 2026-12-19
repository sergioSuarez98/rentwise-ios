import Foundation

/// Presentation-side localization for domain enums. Lives outside the
/// `SearchPreferences` feature so any screen showing property types shares it.
extension PropertyType {
    var localizedName: String {
        switch self {
        case .apartment: String(localized: "property.type.apartment", defaultValue: "Apartment")
        case .house: String(localized: "property.type.house", defaultValue: "House")
        case .studio: String(localized: "property.type.studio", defaultValue: "Studio")
        case .penthouse: String(localized: "property.type.penthouse", defaultValue: "Penthouse")
        }
    }
}
