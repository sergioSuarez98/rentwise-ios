import SwiftUI

/// Root view: tab bar + per-tab NavigationStack driven by RootCoordinator.
struct RootView: View {
    @Environment(RootCoordinator.self) private var coordinator

    var body: some View {
        @Bindable var coordinator = coordinator

        TabView(selection: $coordinator.selectedTab) {
            NavigationStack(path: $coordinator.dashboardPath) {
                DashboardView()
            }
            .tabItem { Label("tab.dashboard", systemImage: "house.fill") }
            .tag(RootCoordinator.Tab.dashboard)

            NavigationStack(path: $coordinator.favoritesPath) {
                FavoritesPlaceholderView()
            }
            .tabItem { Label("tab.favorites", systemImage: "heart") }
            .tag(RootCoordinator.Tab.favorites)

            NavigationStack(path: $coordinator.preferencesPath) {
                PreferencesPlaceholderView()
            }
            .tabItem { Label("tab.preferences", systemImage: "slider.horizontal.3") }
            .tag(RootCoordinator.Tab.preferences)
        }
    }
}

private struct FavoritesPlaceholderView: View {
    var body: some View {
        EmptyStateView(
            systemImage: "heart",
            title: "empty.favorites.title",
            message: "empty.favorites.message"
        )
        .navigationTitle("Favorites")
    }
}

private struct PreferencesPlaceholderView: View {
    var body: some View {
        EmptyStateView(
            systemImage: "slider.horizontal.3",
            title: "empty.preferences.title",
            message: "empty.preferences.message"
        )
        .navigationTitle("Preferences")
    }
}
