import SwiftUI

/// Root view: tab bar + per-tab NavigationStack driven by RootCoordinator.
struct RootView: View {
    @Environment(RootCoordinator.self) private var coordinator
    @Environment(\.propertyRepository) private var propertyRepository
    @Environment(\.searchPreferencesRepository) private var searchPreferencesRepository
    @Environment(\.analyticsService) private var analyticsService
    @Environment(\.aiProvider) private var aiProvider
    @Environment(\.keyValueStore) private var keyValueStore

    var body: some View {
        @Bindable var coordinator = coordinator
        @Bindable var dashboard = coordinator.dashboard

        TabView(selection: $coordinator.selectedTab) {
            NavigationStack(path: $dashboard.path) {
                DashboardView(
                    coordinator: dashboard,
                    repository: propertyRepository,
                    preferencesRepository: searchPreferencesRepository,
                    aiProvider: aiProvider,
                    keyValueStore: keyValueStore
                )
            }
            .tabItem { Label("tab_dashboard", systemImage: "house.fill") }
            .tag(RootCoordinator.Tab.dashboard)

            NavigationStack(path: $coordinator.favoritesPath) {
                FavoritesPlaceholderView()
            }
            .tabItem { Label("tab_favorites", systemImage: "heart") }
            .tag(RootCoordinator.Tab.favorites)

            NavigationStack(path: $coordinator.preferencesPath) {
                SearchPreferencesView(
                    repository: searchPreferencesRepository,
                    analytics: analyticsService
                )
            }
            .tabItem { Label("tab_preferences", systemImage: "slider.horizontal.3") }
            .tag(RootCoordinator.Tab.preferences)
        }
    }
}

private struct FavoritesPlaceholderView: View {
    var body: some View {
        EmptyStateView(
            systemImage: "heart",
            title: "empty_favorites_title",
            message: Text("empty_favorites_message")
        )
        .navigationTitle("screen_favorites_title")
    }
}
