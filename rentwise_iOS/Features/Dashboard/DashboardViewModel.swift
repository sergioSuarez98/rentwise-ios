import Foundation

/// View model for the property feed. Loads all stored properties, matches
/// them against the user's search preferences (`MatchPropertiesUseCase`)
/// and exposes both the "adjusted to my preferences" view and the full feed.
///
/// Scores are AI scores persisted on each property. When the preferences
/// change (detected via their stable key in the key-value store), the feed
/// launches a background re-scoring pass; until it lands, the previously
/// stored scores stay visible.
@MainActor
@Observable
final class DashboardViewModel {
    enum LoadState: Equatable {
        case idle
        case loading
        case loaded
        case failed(String)
    }

    /// Key-value store key holding the stable key of the preferences the
    /// stored scores were computed against.
    private static let scoredPreferencesKey = "scored_preferences_stable_key"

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
    private let aiProvider: any AIProvider
    private let keyValueStore: any KeyValueStore
    /// One re-scoring pass in flight at a time.
    private var rescoreTask: Task<Void, Never>?

    init(
        repository: any PropertyRepository,
        preferencesRepository: any SearchPreferencesRepository,
        aiProvider: any AIProvider,
        keyValueStore: any KeyValueStore
    ) {
        self.repository = repository
        self.preferencesRepository = preferencesRepository
        self.aiProvider = aiProvider
        self.keyValueStore = keyValueStore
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
            rescoreIfNeeded(properties: properties, preferences: preferences)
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
            // The stored score is the AI score, kept fresh against the
            // current preferences; the deterministic fit is the fallback
            // while a property has not been scored yet.
            let score = match.property.score ?? match.score
            return PropertyCard(property: match.property, scoreOverride: score)
        }
    }

    /// Re-scores every property through the AI provider when the preferences
    /// changed since the last pass. Runs at most one pass at a time; the
    /// stored scores stay visible until the new ones land. With the mock
    /// provider this is instant and local; with a real provider it is a
    /// sequence of API calls.
    private func rescoreIfNeeded(properties: [Property], preferences: SearchPreferences) {
        guard !preferences.isEmpty, !properties.isEmpty else { return }
        guard rescoreTask == nil else { return }
        let stableKey = preferences.stableKey
        guard keyValueStore.string(forKey: Self.scoredPreferencesKey) != stableKey else { return }

        let provider = aiProvider
        let repository = self.repository
        let keyValueStore = self.keyValueStore
        rescoreTask = Task { [weak self] in
            for property in properties {
                guard !Task.isCancelled else { return }
                guard let analysis = await AnalyzePropertyUseCase(provider: provider)
                    .execute(property: property, preferences: preferences) else { continue }
                var updated = property
                updated.score = analysis.score
                updated.aiSummary = analysis.summary
                do {
                    try repository.save(updated)
                } catch {
                    RWLog.error(RWLog.ai, "Failed to persist rescored property: \(error)")
                }
            }
            guard !Task.isCancelled else { return }
            keyValueStore.set(stableKey, forKey: Self.scoredPreferencesKey)
            self?.rescoreTask = nil
            // Silent reload: only the scores change, no progress state.
            self?.load()
        }
    }
}
