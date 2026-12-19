import Foundation

/// No-op implementation used when analytics are disabled
/// (public builds without credentials, previews, unit tests).
/// Also serves as the production default until the Firebase adapter lands.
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
