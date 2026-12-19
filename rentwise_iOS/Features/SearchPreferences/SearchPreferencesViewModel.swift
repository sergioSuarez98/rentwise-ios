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
        case notRequired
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
    /// Guards against `.task` re-running on tab re-entry and clobbering
    /// unsaved edits with persisted values.
    private var hasLoadedInitialValues = false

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
        guard !hasLoadedInitialValues else { return }
        hasLoadedInitialValues = true

        let loaded = try? LoadSearchPreferencesUseCase(repository: repository).execute()
        guard let preferences = loaded else { return }

        city = preferences.city
        districtsText = preferences.preferredDistricts.joined(separator: ", ")
        if let maxRent = preferences.maxMonthlyRent {
            maxMonthlyRentText = maxRent.formatted(.number.grouping(.never).precision(.fractionLength(0)))
        }
        minBedrooms = preferences.minBedrooms
        if let surface = preferences.minSurfaceArea {
            minSurfaceAreaText = surface.formatted(.number.grouping(.never).precision(.fractionLength(0)))
        }
        selectedPropertyTypes = preferences.propertyTypes
        switch preferences.petsRequired {
        case .some(true): petsSelection = .required
        case .some(false): petsSelection = .notRequired
        case .none: petsSelection = .indifferent
        }
        requiresGarage = preferences.requiresGarage
        requiresAirConditioning = preferences.requiresAirConditioning
        prefersTerrace = preferences.prefersTerrace
        prefersLongTerm = preferences.prefersLongTerm
        additionalRequirements = preferences.additionalRequirements
    }

    private func buildPreferences() -> SearchPreferences {
        let petsRequired: Bool?
        switch petsSelection {
        case .required: petsRequired = true
        case .notRequired: petsRequired = false
        case .indifferent: petsRequired = nil
        }

        return SearchPreferences(
            city: city.trimmed,
            preferredDistricts: districtsText
                .split(separator: ",")
                .map { String($0).trimmed }
                .filter { !$0.isEmpty },
            maxMonthlyRent: parseNumber(maxMonthlyRentText),
            minBedrooms: minBedrooms,
            minSurfaceArea: parseNumber(minSurfaceAreaText),
            propertyTypes: selectedPropertyTypes,
            requiresGarage: requiresGarage,
            requiresAirConditioning: requiresAirConditioning,
            petsRequired: petsRequired,
            prefersTerrace: prefersTerrace,
            prefersLongTerm: prefersLongTerm,
            additionalRequirements: additionalRequirements.trimmed
        )
    }

    /// Locale-aware parse, paired with the `FormatStyle` rendering in
    /// `loadInitialValues` so both directions accept the user's decimal
    /// separator.
    private func parseNumber(_ text: String) -> Double? {
        try? Double(text, format: .number)
    }
}

private extension String {
    var trimmed: String {
        trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
