import Foundation

/// A single analytics event. Names and parameters are defined by the product
/// taxonomy, never by the underlying analytics SDK.
struct AnalyticsEvent {
    let name: String
    let parameters: [String: String]

    init(_ name: String, parameters: [String: String] = [:]) {
        self.name = name
        self.parameters = parameters
    }
}

/// Product analytics abstraction. The app never imports an analytics SDK
/// directly — concrete adapters live behind this protocol (Firebase, no-op…).
protocol AnalyticsService {
    func track(_ event: AnalyticsEvent)
    func trackScreen(_ name: String)
}
