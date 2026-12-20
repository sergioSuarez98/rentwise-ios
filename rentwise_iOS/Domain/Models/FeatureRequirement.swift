import Foundation

/// How much a feature matters to the user. The three states map directly
/// to the preferences UI: "Imprescindible" (required), "Me gusta"
/// (niceToHave) and "Da igual" (indifferent).
///
/// The deterministic filter (Phase 4) gates on `required`; scoring
/// (Phase 4 heuristic, Phase 5 AI) weighs `niceToHave`.
enum FeatureRequirement: String, Codable, Hashable {
    case indifferent
    case niceToHave
    case required
}

/// The property features a user can express a preference about. Keys are
/// stable raw values: persisted preferences and future AI prompts reference
/// them — never renumber or rename.
enum FeatureRequirementKey: String, Codable, CaseIterable, Hashable {
    case garage
    case elevator
    case storageRoom
    case airConditioning
    case terrace
    case furnished
    case renovated
    case longTerm
}
