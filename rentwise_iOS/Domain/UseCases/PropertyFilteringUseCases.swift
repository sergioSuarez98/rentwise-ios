import Foundation

/// Outcome of evaluating one preference criterion against a property.
/// `unknown` means the listing does not disclose the value: it never
/// hard-fails a requirement (the import rarely knows every feature).
enum CriterionState: Hashable {
    case met
    case unmet
    case unknown
}

/// The criteria the deterministic filter can evaluate, in stable display
/// order (numeric gates first, then type, location, pets, features).
enum MatchCriterion: Hashable {
    case maxRent
    case minBedrooms
    case minSurfaceArea
    case propertyType
    case city
    case district
    case pets
    case feature(FeatureRequirementKey)
}

/// The result of matching one property against the user's preferences:
/// per-criterion checks (for the detail checklist), whether the property
/// passes the gate, and a deterministic 0–100 score.
struct PropertyMatch: Hashable {
    struct Check: Hashable {
        let criterion: MatchCriterion
        let state: CriterionState
        /// `true` when a `.unmet` excludes the property from the filtered
        /// feed (required criteria and hard numbers like budget).
        let isGate: Bool
    }

    let property: Property
    /// Checks the user actually expressed a preference about, in display
    /// order. Empty when the preferences are empty.
    let checks: [Check]
    /// `true` when at least one gate check is `.unmet`.
    let isExcluded: Bool
    /// Deterministic 0–100 fit score. `nil` when no criterion applies.
    /// Known matches count 1, unknowns 0.5, unmet 0.
    let score: Int?
}

/// Matches a set of properties against the user's preferences.
///
/// Semantics:
/// - Hard numbers (budget, size), accepted types, city and pet requirements
///   gate the feed when violated by a known value.
/// - A required feature with a known `false` gates; an unknown (`nil`)
///   value never gates — it renders as "sin información".
/// - Nice-to-have features never gate; they only contribute to the score.
///   This is the deterministic baseline the AI scoring (Phase 5) will
///   refine behind the same interface.
struct MatchPropertiesUseCase {
    init() {}

    func execute(
        properties: [Property],
        preferences: SearchPreferences
    ) -> [PropertyMatch] {
        properties.map { match($0, against: preferences) }
    }

    // MARK: - Private

    private func match(_ property: Property, against preferences: SearchPreferences) -> PropertyMatch {
        var checks: [PropertyMatch.Check] = []

        appendNumericChecks(for: property, preferences: preferences, into: &checks)
        appendTypeCheck(for: property, preferences: preferences, into: &checks)
        appendLocationChecks(for: property, preferences: preferences, into: &checks)
        appendPetsCheck(for: property, preferences: preferences, into: &checks)
        appendFeatureChecks(for: property, preferences: preferences, into: &checks)

        let isExcluded = checks.contains { $0.isGate && $0.state == .unmet }
        return PropertyMatch(
            property: property,
            checks: checks,
            isExcluded: isExcluded,
            score: Self.score(from: checks)
        )
    }

    private func appendNumericChecks(
        for property: Property,
        preferences: SearchPreferences,
        into checks: inout [PropertyMatch.Check]
    ) {
        if let maxRent = preferences.maxMonthlyRent {
            let state: CriterionState = property.monthlyRent <= maxRent ? .met : .unmet
            checks.append(PropertyMatch.Check(criterion: .maxRent, state: state, isGate: true))
        }
        if preferences.minBedrooms > 0 {
            let state: CriterionState
            switch property.bedrooms {
            case .some(let bedrooms) where bedrooms < preferences.minBedrooms: state = .unmet
            case .some: state = .met
            case .none: state = .unknown
            }
            checks.append(PropertyMatch.Check(criterion: .minBedrooms, state: state, isGate: true))
        }
        if let minSurface = preferences.minSurfaceArea {
            let state: CriterionState
            switch property.surfaceArea {
            case .some(let surface) where surface < minSurface: state = .unmet
            case .some: state = .met
            case .none: state = .unknown
            }
            checks.append(PropertyMatch.Check(criterion: .minSurfaceArea, state: state, isGate: true))
        }
    }

    private func appendTypeCheck(
        for property: Property,
        preferences: SearchPreferences,
        into checks: inout [PropertyMatch.Check]
    ) {
        guard !preferences.propertyTypes.isEmpty else { return }
        let state: CriterionState = preferences.propertyTypes.contains(property.propertyType) ? .met : .unmet
        checks.append(PropertyMatch.Check(criterion: .propertyType, state: state, isGate: true))
    }

    private func appendLocationChecks(
        for property: Property,
        preferences: SearchPreferences,
        into checks: inout [PropertyMatch.Check]
    ) {
        if !preferences.city.isEmpty {
            let state: CriterionState
            if property.city.isEmpty {
                state = .unknown
            } else if property.city.localizedCaseInsensitiveContains(preferences.city)
                || preferences.city.localizedCaseInsensitiveContains(property.city) {
                state = .met
            } else {
                state = .unmet
            }
            checks.append(PropertyMatch.Check(criterion: .city, state: state, isGate: true))
        }
        if !preferences.preferredDistricts.isEmpty {
            let state: CriterionState
            if let district = property.district, !district.isEmpty {
                let matches = preferences.preferredDistricts.contains {
                    district.localizedCaseInsensitiveContains($0)
                        || $0.localizedCaseInsensitiveContains(district)
                }
                state = matches ? .met : .unmet
            } else {
                state = .unknown
            }
            // Preferred zones are a preference, not a gate: listings outside
            // them stay in the feed, just scored lower.
            checks.append(PropertyMatch.Check(criterion: .district, state: state, isGate: false))
        }
    }

    private func appendPetsCheck(
        for property: Property,
        preferences: SearchPreferences,
        into checks: inout [PropertyMatch.Check]
    ) {
        guard let petsRequired = preferences.petsRequired else { return }
        let state: CriterionState
        switch property.allowsPets {
        case .some(let allowed) where allowed == petsRequired: state = .met
        case .some: state = .unmet
        case .none: state = .unknown
        }
        checks.append(PropertyMatch.Check(criterion: .pets, state: state, isGate: true))
    }

    private func appendFeatureChecks(
        for property: Property,
        preferences: SearchPreferences,
        into checks: inout [PropertyMatch.Check]
    ) {
        for key in FeatureRequirementKey.allCases {
            let requirement = preferences.requirement(for: key)
            guard requirement != .indifferent else { continue }

            let state: CriterionState
            switch property.value(for: key) {
            case .some(true):
                state = .met
            case .some(false):
                state = .unmet
            case .none:
                state = .unknown
            }
            checks.append(PropertyMatch.Check(
                criterion: .feature(key),
                state: state,
                isGate: requirement == .required
            ))
        }
    }

    /// Deterministic score: known matches weigh 1, unknowns 0.5, unmet 0.
    private static func score(from checks: [PropertyMatch.Check]) -> Int? {
        guard !checks.isEmpty else { return nil }
        let weight = checks.reduce(0.0) { partial, check in
            switch check.state {
            case .met: partial + 1
            case .unknown: partial + 0.5
            case .unmet: partial
            }
        }
        return Int((weight / Double(checks.count) * 100).rounded())
    }
}

extension Property {
    /// The boolean feature value a criterion refers to.
    func value(for key: FeatureRequirementKey) -> Bool? {
        switch key {
        case .garage: hasGarage
        case .elevator: hasElevator
        case .storageRoom: hasStorageRoom
        case .airConditioning: hasAirConditioning
        case .terrace: hasTerrace
        case .furnished: isFurnished
        case .renovated: isRenovated
        case .longTerm: isLongTermRental
        }
    }

    /// Sets the boolean feature value a criterion refers to.
    mutating func setValue(_ value: Bool?, for key: FeatureRequirementKey) {
        switch key {
        case .garage: hasGarage = value
        case .elevator: hasElevator = value
        case .storageRoom: hasStorageRoom = value
        case .airConditioning: hasAirConditioning = value
        case .terrace: hasTerrace = value
        case .furnished: isFurnished = value
        case .renovated: isRenovated = value
        case .longTerm: isLongTermRental = value
        }
    }
}
