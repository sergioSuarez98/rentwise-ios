import Foundation

/// Key-less AI provider that keeps the app fully demoable without network
/// or API credentials (repo convention).
///
/// - `analyze` delegates the score to the deterministic matching engine and
///   composes the summary from localized templates, so mock behavior is
///   predictable and consistent with the feed's gate.
/// - `enrich` applies Spanish keyword heuristics over the listing text.
///   Only confident matches set a value; anything ambiguous stays `nil`
///   (unknown), which is exactly what the tri-state model expects.
struct MockAIProvider: AIProvider {
    func analyze(_ property: Property, preferences: SearchPreferences) async throws -> AIAnalysis {
        let match = MatchPropertiesUseCase()
            .execute(properties: [property], preferences: preferences)
            .first
        guard let checks = match?.checks, let score = match?.score else {
            // Preferences are empty: nothing to score against. The use case
            // guards this too, but the provider stays self-contained.
            throw AIProviderError.unusableOutput
        }

        return AIAnalysis(score: score, summary: Self.summary(from: checks))
    }

    func enrich(_ draft: PropertyDraft, pageText: String?) async throws -> PropertyDraft {
        guard let pageText, !pageText.isEmpty else { return draft }
        var result = draft
        let text = pageText
            .folding(options: .diacriticInsensitive, locale: Locale(identifier: "es"))
            .lowercased()

        for key in FeatureRequirementKey.allCases where result.value(for: key) == nil {
            result.setValue(Self.extractFlag(keywords: Self.featureKeywords[key], in: text), for: key)
        }
        if result.allowsPets == nil {
            result.allowsPets = Self.extractFlag(keywords: Self.petsKeywords, in: text)
        }
        return result
    }

    // MARK: - Summary

    /// Template-based summary: overall count, then the failed criteria and
    /// the undisclosed ones, mirroring the detail checklist.
    private static func summary(from checks: [PropertyMatch.Check]) -> String {
        let met = checks.filter { $0.state == .met }.count
        var parts = [String(localized: "ai_mock_summary_base",
                            defaultValue: "Meets \(met) of \(checks.count) criteria.")]

        let unmet = names(of: checks, state: .unmet)
        if !unmet.isEmpty {
            parts.append(String(localized: "ai_mock_summary_unmet",
                                defaultValue: " Does not meet: \(list(unmet))."))
        }
        let unknown = names(of: checks, state: .unknown)
        if !unknown.isEmpty {
            parts.append(String(localized: "ai_mock_summary_unknown",
                                defaultValue: " No information about: \(list(unknown))."))
        }
        return parts.joined()
    }

    private static func names(of checks: [PropertyMatch.Check], state: CriterionState) -> [String] {
        checks.filter { $0.state == state }.map { $0.criterion.localizedName }
    }

    private static func list(_ names: [String]) -> String {
        names.joined(separator: ", ")
    }

    // MARK: - Keyword extraction

    /// Extracts a tri-state flag: negative patterns win (a listing saying
    /// "sin ascensor" must not be flipped by a stray "ascensor" elsewhere),
    /// then positive ones; no match means unknown.
    private static func extractFlag(keywords: (positive: [String], negative: [String])?, in text: String) -> Bool? {
        guard let keywords else { return nil }
        if keywords.negative.contains(where: { text.contains($0) }) { return false }
        if keywords.positive.contains(where: { text.contains($0) }) { return true }
        return nil
    }

    /// Keywords are unaccented: the haystack is folded with
    /// `.diacriticInsensitive` before matching.
    private static let featureKeywords: [FeatureRequirementKey: (positive: [String], negative: [String])] = [
        .garage: (
            positive: ["garaje", "plaza de garaje", "parking"],
            negative: ["sin garaje", "sin plaza de garaje", "sin parking"]
        ),
        .elevator: (
            positive: ["ascensor"],
            negative: ["sin ascensor"]
        ),
        .storageRoom: (
            positive: ["trastero"],
            negative: ["sin trastero"]
        ),
        .airConditioning: (
            positive: ["aire acondicionado", "frio/calor", "climatizacion"],
            negative: ["sin aire acondicionado", "sin climatizacion"]
        ),
        .terrace: (
            positive: ["terraza", "porche"],
            negative: ["sin terraza"]
        ),
        .furnished: (
            positive: ["amueblado", "con muebles", "totalmente equipado"],
            negative: ["sin muebles", "sin amueblar", "no amueblado"]
        ),
        .renovated: (
            positive: ["reformado", "renovado", "obra nueva", "rehabilitado"],
            negative: ["sin reformar", "para reformar", "a reformar", "por reformar"]
        ),
        .longTerm: (
            positive: ["larga duracion", "alquiler anual", "estancia prolongada"],
            negative: ["de temporada", "por temporada", "corta duracion", "por meses"]
        ),
    ]

    private static let petsKeywords: (positive: [String], negative: [String]) = (
        positive: ["se admiten mascotas", "admiten mascotas", "mascotas permitidas",
                   "acepta mascotas", "pet friendly"],
        negative: ["no se admiten mascotas", "no admiten mascotas", "no se aceptan mascotas",
                   "prohibidas las mascotas", "no mascotas", "no pets"]
    )
}
