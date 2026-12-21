import Foundation

/// Result of analyzing one property against the user's preferences.
/// `summary` is a brief natural-language explanation of what matches and
/// what does not; `nil` when the provider could not produce one (e.g. the
/// deterministic fallback after a provider failure).
struct AIAnalysis: Hashable {
    /// Fit score, 0–100.
    let score: Int
    let summary: String?
}

/// Errors surfaced by AI providers on unusable responses (as opposed to
/// transport failures, which surface as `NetworkError`).
enum AIProviderError: Error, LocalizedError {
    /// The response could not be parsed into the expected shape.
    case invalidResponse
    /// The model ended the response without producing the requested output
    /// (refusal or truncated generation).
    case unusableOutput

    var errorDescription: String? {
        switch self {
        case .invalidResponse:
            String(localized: "ai_error_invalidResponse",
                   defaultValue: "The AI response could not be processed.")
        case .unusableOutput:
            String(localized: "ai_error_unusableOutput",
                   defaultValue: "The AI did not return a usable analysis.")
        }
    }
}

/// Swappable AI provider. The app ships with `MockAIProvider` (local
/// heuristics, no network, no keys) and a real `ClaudeAIProvider` adapter;
/// the composition root picks one from `AppConfiguration.aiProviderType`.
///
/// Every capability is best-effort from the caller's point of view: a
/// failed analysis falls back to the deterministic engine, and a failed
/// enrichment leaves the draft as parsed.
protocol AIProvider {
    /// Analyzes one property against the user's preferences: a 0–100 fit
    /// score and a brief explanation of what matches and what does not.
    func analyze(_ property: Property, preferences: SearchPreferences) async throws -> AIAnalysis

    /// Enriches an imported draft with fields the deterministic HTML parser
    /// could not extract (features, pets, district…). Implementations must
    /// only fill unknown (`nil`) fields, never overwrite parsed ones.
    func enrich(_ draft: PropertyDraft, pageText: String?) async throws -> PropertyDraft
}
