import Foundation
import Observation

/// View model for the search preferences screen. Holds an explicit,
/// editable snapshot of the preferences and persists it through
/// `SaveSearchPreferencesUseCase`.
@MainActor
@Observable
final class SearchPreferencesViewModel {
    /// Tri-state UI mapping for the pets requirement.
    enum PetsSelection: Hashable {
        case indifferent
        case required
    }

    // MARK: Editable state

    var city = ""
    var districtsText = ""
    var maxMonthlyRentText = ""
    var minBedrooms = 0
    var minSurfaceAreaText = ""
    var selectedPropertyTypes: Set<PropertyType> = []
    var petsSelection: PetsSelection = .indifferent
    var requiresGarage = false
    var requiresAirConditioning = false
    var prefersTerrace = false
    var prefersLongTerm = false
    var additionalRequirements = ""

    // MARK: Effect state

    enum SaveState: Hashable {
        case idle
        case saved
        case failed(String)
    }

    private(set) var saveState: SaveState = .idle

    private let repository: any SearchPreferencesRepository
    private let analytics: any AnalyticsService

    init(
        repository: any SearchPreferencesRepository,
        analytics: any AnalyticsService
    ) {
        self.repository = repository
        self.analytics = analytics
    }

    func save() {
        do {
            try SaveSearchPreferencesUseCase(repository: repository).execute(buildPreferences())
            saveState = .saved
            analytics.track(AnalyticsEvent("preferences_saved", parameters: [
                "has_city": city.isEmpty ? "no" : "yes",
                "has_max_rent": maxMonthlyRentText.trimmingCharacters(in: .whitespaces).isEmpty ? "no" : "yes",
                "requires_garage": requiresGarage ? "yes" : "no"
            ]))
        } catch {
            saveState = .failed(error.localizedDescription)
            RWLog.error(RWLog.persistence, "Failed to save preferences: \(error)")
        }
    }

    // MARK: Private

    /// Loads persisted preferences. Called from `.task`, never from `init`:
    /// SwiftData fetches must not run during SwiftUI view construction.
    func loadInitialValues() {
        let loaded = try? LoadSearchPreferencesUseCase(repository: repository).execute()
        guard let preferences = loaded else { return }

        city = preferences.city
        districtsText = preferences.preferredDistricts.joined(separator: ", ")
        if let maxRent = preferences.maxMonthlyRent {
            maxMonthlyRentText = String(format: "%.0f", maxRent)
        }
        minBedrooms = preferences.minBedrooms
        if let surface = preferences.minSurfaceArea {
            minSurfaceAreaText = String(format: "%.0f", surface)
        }
        selectedPropertyTypes = preferences.propertyTypes
        petsSelection = preferences.petsRequired == true ? .required : .indifferent
        requiresGarage = preferences.requiresGarage
        requiresAirConditioning = preferences.requiresAirConditioning
        prefersTerrace = preferences.prefersTerrace
        prefersLongTerm = preferences.prefersLongTerm
        additionalRequirements = preferences.additionalRequirements
    }

    private func buildPreferences() -> SearchPreferences {
        SearchPreferences(
            city: city.trimmed,
            preferredDistricts: districtsText
                .split(separator: ",")
                .map { String($0).trimmed }
                .filter { !$0.isEmpty },
            maxMonthlyRent: Double(maxMonthlyRentText.replacingOccurrences(of: ",", with: ".")),
            minBedrooms: minBedrooms,
            minSurfaceArea: Double(minSurfaceAreaText.replacingOccurrences(of: ",", with: ".")),
            propertyTypes: selectedPropertyTypes,
            requiresGarage: requiresGarage,
            requiresAirConditioning: requiresAirConditioning,
            petsRequired: petsSelection == .required ? true : nil,
            prefersTerrace: prefersTerrace,
            prefersLongTerm: prefersLongTerm,
            additionalRequirements: additionalRequirements.trimmed
        )
    }
}

private extension String {
    var trimmed: String {
        trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
