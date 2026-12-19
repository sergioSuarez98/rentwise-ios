import SwiftUI

/// Root coordinator: owns tab selection and per-tab navigation paths
/// as value types. Feature coordinators will extend this as flows appear.
@MainActor
@Observable
final class RootCoordinator {
    enum Tab: Hashable {
        case dashboard
        case favorites
        case preferences
    }

    var selectedTab: Tab = .dashboard
    var dashboardPath = NavigationPath()
    var favoritesPath = NavigationPath()
    var preferencesPath = NavigationPath()
}
