import Foundation

/// Reads application configuration from the Info.plist (populated via .xcconfig files).
/// No values are hardcoded: everything comes from build configuration.
struct AppConfiguration {
    let aiProviderType: String
    /// Anthropic API key, injected from the gitignored `Secrets.xcconfig`
    /// (`AI_API_KEY`). Empty in mock mode.
    let aiAPIKey: String
    /// Messages API model id (e.g. "claude-haiku-5-5").
    let aiModel: String
    let isFirebaseAnalyticsEnabled: Bool

    init(bundle: Bundle = .main) {
        let info = bundle.infoDictionary ?? [:]
        self.aiProviderType = info["AIProviderType"] as? String ?? "mock"
        self.aiAPIKey = info["AIAPIKey"] as? String ?? ""
        self.aiModel = info["AIModel"] as? String ?? "claude-haiku-5-5"
        self.isFirebaseAnalyticsEnabled = (info["FirebaseAnalyticsEnabled"] as? String) == "YES"
    }
}
