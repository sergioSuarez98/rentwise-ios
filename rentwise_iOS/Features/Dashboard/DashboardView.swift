import SwiftUI

/// Dashboard tab: the property feed. Navigation (detail push, import sheet)
/// is owned by `DashboardCoordinator`. When the user has saved preferences,
/// a segmented control switches between the adjusted feed and all properties.
struct DashboardView: View {
    private let coordinator: DashboardCoordinator
    @Environment(RootCoordinator.self) private var rootCoordinator
    @State private var viewModel: DashboardViewModel

    init(
        coordinator: DashboardCoordinator,
        repository: any PropertyRepository,
        preferencesRepository: any SearchPreferencesRepository,
        aiProvider: any AIProvider,
        keyValueStore: any KeyValueStore
    ) {
        self.coordinator = coordinator
        _viewModel = State(initialValue: DashboardViewModel(
            repository: repository,
            preferencesRepository: preferencesRepository,
            aiProvider: aiProvider,
            keyValueStore: keyValueStore
        ))
    }

    var body: some View {
        @Bindable var coordinator = coordinator

        ScrollView {
            LazyVStack(spacing: RWSpacing.m) {
                switch viewModel.state {
                case .idle, .loading:
                    ProgressView()
                        .padding(.top, RWSpacing.xxl)
                case .failed(let message):
                    errorState(message)
                case .loaded:
                    if viewModel.hasPreferences {
                        filterToggle
                    }
                    if viewModel.cards.isEmpty {
                        if viewModel.hasPreferences && viewModel.showsOnlyMatching {
                            filteredEmptyState
                        } else {
                            emptyState
                        }
                    } else {
                        feed
                    }
                }
            }
            .padding(.horizontal, RWSpacing.l)
            .padding(.vertical, RWSpacing.l)
        }
        .background(.rwSurface)
        .navigationTitle("Rentwise")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    coordinator.showImport()
                } label: {
                    Image(systemName: "plus")
                }
                .accessibilityLabel(Text("feed_import_accessibility"))
            }
        }
        .sheet(item: $coordinator.activeSheet) { sheet in
            switch sheet {
            case .importProperty:
                ImportPropertyView(onComplete: { propertyID in
                    coordinator.didImportProperty(id: propertyID)
                })
            }
        }
        .navigationDestination(for: DashboardCoordinator.Destination.self) { destination in
            switch destination {
            case .detail(let propertyID):
                PropertyDetailView(propertyID: propertyID)
            }
        }
        .task {
            viewModel.load()
        }
        .refreshable {
            viewModel.refresh()
        }
    }

    private var feed: some View {
        ForEach(viewModel.cards) { card in
            Button {
                coordinator.showDetail(id: card.id)
            } label: {
                PropertyCardView(card: card)
            }
            .buttonStyle(.plain)
        }
    }

    /// Switch between "adjusted to my preferences" and the full feed.
    @ViewBuilder
    private var filterToggle: some View {
        Picker("feed_filter_accessibility", selection: $viewModel.showsOnlyMatching) {
            Text("feed_filter_matching \(viewModel.matchingCount)").tag(true)
            Text("feed_filter_all").tag(false)
        }
        .pickerStyle(.segmented)
    }

    private var emptyState: some View {
        EmptyStateView(
            systemImage: "house",
            title: "feed_empty_title",
            message: Text("feed_empty_message")
        )
        .padding(.top, RWSpacing.xxl)
    }

    /// No property passes the saved preferences: offer a direct path to
    /// review them.
    private var filteredEmptyState: some View {
        VStack(spacing: RWSpacing.m) {
            EmptyStateView(
                systemImage: "slider.horizontal.3",
                title: "feed_filter_empty_title",
                message: Text("feed_filter_empty_message")
            )
            Button("feed_filter_empty_cta") {
                rootCoordinator.selectedTab = .preferences
            }
            .buttonStyle(.borderedProminent)
        }
        .padding(.top, RWSpacing.xxl)
    }

    private func errorState(_ message: String) -> some View {
        VStack(spacing: RWSpacing.m) {
            EmptyStateView(
                systemImage: "exclamationmark.triangle",
                title: "feed_error_title",
                message: Text(verbatim: message)
            )
            Button("feed_error_retry") {
                viewModel.refresh()
            }
            .buttonStyle(.borderedProminent)
        }
        .padding(.top, RWSpacing.xxl)
    }
}
