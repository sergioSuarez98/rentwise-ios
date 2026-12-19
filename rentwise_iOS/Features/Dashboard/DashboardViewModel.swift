import Foundation

/// View model for the property feed. Loads all stored properties and maps
/// them to presentation cards.
@MainActor
@Observable
final class DashboardViewModel {
    enum LoadState: Equatable {
        case idle
        case loading
        case loaded
        case failed(String)
    }

    private(set) var state: LoadState = .idle
    private(set) var cards: [PropertyCard] = []

    private let repository: any PropertyRepository

    init(repository: any PropertyRepository) {
        self.repository = repository
    }

    /// Loads the feed. Only performs work from the idle state so `.task`
    /// re-running on tab re-entry does not visibly reload the feed.
    func load() {
        guard state == .idle else { return }
        state = .loading
        do {
            let properties = try FetchPropertiesUseCase(repository: repository).execute()
            cards = properties.map(PropertyCard.init)
            state = .loaded
        } catch {
            RWLog.error(RWLog.app, "Failed to load feed: \(error)")
            state = .failed(error.localizedDescription)
        }
    }

    /// Pull-to-refresh: forces a reload regardless of state.
    func refresh() {
        state = .idle
        load()
    }
}
