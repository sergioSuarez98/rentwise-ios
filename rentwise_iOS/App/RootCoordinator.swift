import SwiftUI

/// Root coordinator: owns tab selection and retains the per-feature flow
/// coordinators. Feature coordinators own their own navigation paths —
/// the root never decides feature navigation.
@MainActor
@Observable
final class RootCoordinator {
    enum Tab: Hashable {
        case dashboard
        case favorites
        case preferences
    }

    var selectedTab: Tab = .dashboard
    let dashboard = DashboardCoordinator()
    var favoritesPath = NavigationPath()
    var preferencesPath = NavigationPath()
}
