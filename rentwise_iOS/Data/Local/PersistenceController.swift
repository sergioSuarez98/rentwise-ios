import Foundation
import SwiftData

/// Owns the SwiftData container and provides contexts.
/// The app works offline entirely from local storage.
/// Created once by `AppServices.configure()` — never create a second
/// instance, two containers on the same store file are not supported.
@MainActor
final class PersistenceController {
    let container: ModelContainer

    init(inMemory: Bool = false) {
        let schema = Schema([PropertyEntity.self, SearchPreferencesEntity.self])
        let supportURL = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        let storeURL = supportURL.appendingPathComponent("rentwise.store")
        let configuration: ModelConfiguration
        if inMemory {
            configuration = ModelConfiguration(isStoredInMemoryOnly: true)
        } else {
            // Explicit store URL: creating Application Support ourselves avoids
            // relying on SwiftData's implicit default-store location.
            try? FileManager.default.createDirectory(at: supportURL, withIntermediateDirectories: true)
            configuration = ModelConfiguration(url: storeURL)
        }
        do {
            container = try ModelContainer(for: schema, configurations: [configuration])
        } catch {
            // A store from an incompatible schema version (or corrupted data)
            // must not crash the app nor silently drop persistence: delete
            // the incompatible files and retry on disk once. Only a failure
            // of that retry falls back to in-memory.
            if !inMemory {
                RWLog.error(RWLog.persistence, "Failed to create ModelContainer: \(error). Deleting incompatible store and retrying.")
                for suffix in ["", "-wal", "-shm"] {
                    try? FileManager.default.removeItem(at: URL(fileURLWithPath: storeURL.path + suffix))
                }
                do {
                    container = try ModelContainer(for: schema, configurations: [configuration])
                    return
                } catch {
                    RWLog.error(RWLog.persistence, "Retry after store deletion failed: \(error). Falling back to in-memory store.")
                }
            } else {
                RWLog.error(RWLog.persistence, "Failed to create in-memory ModelContainer: \(error).")
            }
            let fallbackConfiguration = ModelConfiguration(isStoredInMemoryOnly: true)
            do {
                container = try ModelContainer(for: schema, configurations: [fallbackConfiguration])
            } catch {
                fatalError("Could not create even an in-memory ModelContainer: \(error)")
            }
        }
    }

    var mainContext: ModelContext {
        container.mainContext
    }

    /// A dedicated context for the app's repositories. Unlike
    /// `container.mainContext`, it is not bound to SwiftData's main-actor
    /// machinery, which traps when fetched from inside SwiftUI's render
    /// lifecycle on iOS 26. All repository access is serialized on the
    /// main actor, so a single shared context is safe.
    lazy var repositoryContext: ModelContext = ModelContext(container)
}
