import Foundation

/// Configurable AI provider test double: returns canned results (or throws)
/// without touching the network. `MockAIProvider` is NOT a test double — it
/// is the key-less production provider; use this stub in tests instead.
struct StubAIProvider: AIProvider {
    var analysis: AIAnalysis?
    var error: Error?
    var enrichedDraft: PropertyDraft?

    func analyze(_ property: Property, preferences: SearchPreferences) async throws -> AIAnalysis {
        if let error { throw error }
        return analysis ?? AIAnalysis(score: 50, summary: nil)
    }

    func enrich(_ draft: PropertyDraft, pageText: String?) async throws -> PropertyDraft {
        if let error { throw error }
        return enrichedDraft ?? draft
    }
}
