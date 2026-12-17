import Foundation

/// Abstraction over simple key-value persistence.
/// Enables swapping UserDefaults for App Storage or an in-memory store in tests.
protocol KeyValueStore {
    func string(forKey key: String) -> String?
    func set(_ value: String?, forKey key: String)
    func bool(forKey key: String) -> Bool
    func set(_ value: Bool, forKey key: String)
    func integer(forKey key: String) -> Int
    func set(_ value: Int, forKey key: String)
    func data(forKey key: String) -> Data?
    func set(_ value: Data?, forKey key: String)
    func removeValue(forKey key: String)
}

/// UserDefaults-backed implementation.
struct UserDefaultsKeyValueStore: KeyValueStore {
    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    func string(forKey key: String) -> String? {
        defaults.string(forKey: key)
    }

    func set(_ value: String?, forKey key: String) {
        defaults.set(value, forKey: key)
    }

    func bool(forKey key: String) -> Bool {
        defaults.bool(forKey: key)
    }

    func set(_ value: Bool, forKey key: String) {
        defaults.set(value, forKey: key)
    }

    func integer(forKey key: String) -> Int {
        defaults.integer(forKey: key)
    }

    func set(_ value: Int, forKey key: String) {
        defaults.set(value, forKey: key)
    }

    func data(forKey key: String) -> Data? {
        defaults.data(forKey: key)
    }

    func set(_ value: Data?, forKey key: String) {
        defaults.set(value, forKey: key)
    }

    func removeValue(forKey key: String) {
        defaults.removeObject(forKey: key)
    }
}

/// In-memory implementation for previews and unit tests.
final class InMemoryKeyValueStore: KeyValueStore {
    private var storage: [String: Any] = [:]

    func string(forKey key: String) -> String? { storage[key] as? String }
    func set(_ value: String?, forKey key: String) { storage[key] = value }

    func bool(forKey key: String) -> Bool { storage[key] as? Bool ?? false }
    func set(_ value: Bool, forKey key: String) { storage[key] = value }

    func integer(forKey key: String) -> Int { storage[key] as? Int ?? 0 }
    func set(_ value: Int, forKey key: String) { storage[key] = value }

    func data(forKey key: String) -> Data? { storage[key] as? Data }
    func set(_ value: Data?, forKey key: String) { storage[key] = value }

    func removeValue(forKey key: String) { storage.removeValue(forKey: key) }
}
