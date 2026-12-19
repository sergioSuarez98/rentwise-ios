import Foundation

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
