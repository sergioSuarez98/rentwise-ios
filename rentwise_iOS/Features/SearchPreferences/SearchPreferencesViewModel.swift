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
    /// Per-feature requirement (required / nice to have / indifferent),
    /// exactly as the user expresses it. Missing keys = indifferent.
    var featureRequirements: [FeatureRequirementKey: FeatureRequirement] = [:]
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

    /// Sets the requirement for one feature (drives the segmented pickers).
    func setRequirement(_ requirement: FeatureRequirement, for key: FeatureRequirementKey) {
        featureRequirements[key] = requirement
    }

    func save() {
        do {
            try SaveSearchPreferencesUseCase(repository: repository).execute(buildPreferences())
            saveState = .saved
            let requiredCount = featureRequirements.values.filter { $0 == .required }.count
            analytics.track(AnalyticsEvent("preferences_saved", parameters: [
                "has_city": city.isEmpty ? "no" : "yes",
                "has_max_rent": maxMonthlyRentText.trimmingCharacters(in: .whitespaces).isEmpty ? "no" : "yes",
                "required_features_count": String(requiredCount)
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
        featureRequirements = preferences.featureRequirements
        additionalRequirements = preferences.additionalRequirements
    }

    private func buildPreferences() -> SearchPreferences {
        let petsRequired: Bool?
        switch petsSelection {
        case .required: petsRequired = true
        case .notRequired: petsRequired = false
        case .indifferent: petsRequired = nil
        }

        // Drop indifferent entries: absence means indifferent in the domain.
        let requirements = featureRequirements.filter { $0.value != .indifferent }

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
            featureRequirements: requirements,
            petsRequired: petsRequired,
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
