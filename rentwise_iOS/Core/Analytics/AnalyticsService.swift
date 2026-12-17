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

/// No-op implementation used when analytics are disabled
/// (public builds without credentials, previews, unit tests).
struct NoopAnalyticsService: AnalyticsService {
    func track(_ event: AnalyticsEvent) {}
    func trackScreen(_ name: String) {}
}

#if DEBUG
/// Debug implementation that logs events to the console instead of sending them.
struct LoggingAnalyticsService: AnalyticsService {
    func track(_ event: AnalyticsEvent) {
        RWLog.debug(RWLog.analytics, "📈 \(event.name) \(event.parameters)")
    }

    func trackScreen(_ name: String) {
        RWLog.debug(RWLog.analytics, "📱 screen: \(name)")
    }
}
#endif
