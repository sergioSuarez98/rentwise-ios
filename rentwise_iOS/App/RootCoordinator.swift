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

    func path(for tab: Tab) -> NavigationPath {
        switch tab {
        case .dashboard: dashboardPath
        case .favorites: favoritesPath
        case .preferences: preferencesPath
        }
    }

    func append(_ value: any Hashable, to tab: Tab) {
        switch tab {
        case .dashboard: dashboardPath.append(value)
        case .favorites: favoritesPath.append(value)
        case .preferences: preferencesPath.append(value)
        }
    }

    func popToRoot(of tab: Tab) {
        switch tab {
        case .dashboard: dashboardPath = NavigationPath()
        case .favorites: favoritesPath = NavigationPath()
        case .preferences: preferencesPath = NavigationPath()
        }
    }
}
