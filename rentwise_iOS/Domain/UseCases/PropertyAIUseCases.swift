import Foundation

/// Analyzes one property against the user's preferences through the AI
/// provider. Best-effort by design: when the provider fails, it falls back
/// to the deterministic engine's score (without a summary) so the analysis
/// never blocks saving, importing or rescoring.
struct AnalyzePropertyUseCase {
    let provider: any AIProvider

    /// Returns the analysis, or `nil` when the preferences are empty (there
    /// is nothing to score against) or no score could be produced at all.
    func execute(property: Property, preferences: SearchPreferences) async -> AIAnalysis? {
        guard !preferences.isEmpty else { return nil }
        do {
            return try await provider.analyze(property, preferences: preferences)
        } catch {
            RWLog.error(RWLog.ai, "AI analysis failed, falling back to the deterministic score: \(error)")
            guard let score = MatchPropertiesUseCase()
                .execute(properties: [property], preferences: preferences)
                .first?.score else {
                return nil
            }
            return AIAnalysis(score: score, summary: nil)
        }
    }
}
