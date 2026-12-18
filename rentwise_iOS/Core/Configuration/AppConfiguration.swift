import Foundation

/// Reads application configuration from the Info.plist (populated via .xcconfig files).
/// No values are hardcoded: everything comes from build configuration.
struct AppConfiguration {
    let aiProviderType: String
    let isFirebaseAnalyticsEnabled: Bool

    init(bundle: Bundle = .main) {
        let info = bundle.infoDictionary ?? [:]
        self.aiProviderType = info["AIProviderType"] as? String ?? "mock"
        self.isFirebaseAnalyticsEnabled = (info["FirebaseAnalyticsEnabled"] as? String) == "YES"
    }
}
