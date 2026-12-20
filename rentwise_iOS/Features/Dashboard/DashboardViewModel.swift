import Foundation

/// View model for the property feed. Loads all stored properties, matches
/// them against the user's search preferences (`MatchPropertiesUseCase`)
/// and exposes both the "adjusted to my preferences" view and the full feed.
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
    /// Number of properties that pass the preferences gate.
    private(set) var matchingCount = 0
    /// `true` when the user expressed at least one criterion.
    private(set) var hasPreferences = false
    /// Whether the feed shows only matching properties. Only meaningful
    /// when `hasPreferences`; the view hides the toggle otherwise.
    /// Rebuilds the cards in place so the toggle reacts instantly.
    var showsOnlyMatching = true {
        didSet {
            guard oldValue != showsOnlyMatching, state == .loaded else { return }
            load()
        }
    }

    private let repository: any PropertyRepository
    private let preferencesRepository: any SearchPreferencesRepository

    init(
        repository: any PropertyRepository,
        preferencesRepository: any SearchPreferencesRepository
    ) {
        self.repository = repository
        self.preferencesRepository = preferencesRepository
    }

    /// Loads (or reloads) the feed. Safe to call again on tab re-entry:
    /// re-running recomputes silently (e.g. after editing preferences) and
    /// only the first load shows the progress state.
    func load() {
        if state == .idle {
            state = .loading
        }
        do {
            let properties = try FetchPropertiesUseCase(repository: repository).execute()
            let preferences = (try? LoadSearchPreferencesUseCase(repository: preferencesRepository).execute())
                ?? SearchPreferences()
            rebuildCards(properties: properties, preferences: preferences)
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

    // MARK: Private

    private func rebuildCards(properties: [Property], preferences: SearchPreferences) {
        hasPreferences = !preferences.isEmpty
        let matches = MatchPropertiesUseCase().execute(properties: properties, preferences: preferences)
        matchingCount = matches.filter { !$0.isExcluded }.count

        let visibleMatches = showsOnlyMatching && hasPreferences
            ? matches.filter { !$0.isExcluded }
            : matches

        cards = visibleMatches.map { match in
            // With preferences, the feed score is the deterministic fit;
            // without them, fall back to the stored (AI/demo) score.
            let score = hasPreferences ? match.score : match.property.score
            return PropertyCard(property: match.property, scoreOverride: score)
        }
    }
}
