import Foundation

/// The current end-user identity + traits, persisted across launches so a known
/// user keeps their frequency caps and identity. Mirrors the web SDK's store.
/// Thread-safe: the event queue reads identity off the main thread while
/// identify/reset write on the main thread.
final class UserStore {
    private let defaults: UserDefaults
    private let lock = NSRecursiveLock()
    private let anonKey = "wakeline.anonId"
    private let extKey = "wakeline.externalId"
    private let traitsKey = "wakeline.traits"

    private var _anonId: String
    private var _externalId: String?
    private var _traits: [String: JSONValue]

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        if let saved = defaults.string(forKey: anonKey) {
            _anonId = saved
        } else {
            _anonId = "anon_" + UUID().uuidString.lowercased()
            defaults.set(_anonId, forKey: anonKey)
        }
        _externalId = defaults.string(forKey: extKey)
        if let data = defaults.data(forKey: traitsKey),
           let decoded = try? JSONDecoder().decode([String: JSONValue].self, from: data) {
            _traits = decoded
        } else {
            _traits = [:]
        }
    }

    // MARK: - Thread-safe accessors

    var anonId: String { sync { _anonId } }
    var externalId: String? { sync { _externalId } }
    var traits: [String: JSONValue] { sync { _traits } }
    var effectiveId: String { sync { _externalId ?? _anonId } }
    var isLoggedIn: Bool { sync { _externalId != nil } }

    func identify(_ id: String, traits newTraits: [String: JSONValue]) {
        sync {
            _externalId = id
            defaults.set(id, forKey: extKey)
            for (k, v) in newTraits { _traits[k] = v } // merge
            persistTraitsLocked()
        }
    }

    func merge(traits newTraits: [String: JSONValue]) {
        sync {
            for (k, v) in newTraits { _traits[k] = v }
            persistTraitsLocked()
        }
    }

    /// Forget the user on logout (keeps a fresh anonymous identity).
    func reset() {
        sync {
            _externalId = nil
            _traits = [:]
            _anonId = "anon_" + UUID().uuidString.lowercased()
            defaults.removeObject(forKey: extKey)
            defaults.removeObject(forKey: traitsKey)
            defaults.set(_anonId, forKey: anonKey)
        }
    }

    private func persistTraitsLocked() {
        if let data = try? JSONEncoder().encode(_traits) {
            defaults.set(data, forKey: traitsKey)
        }
    }

    @discardableResult
    private func sync<T>(_ body: () -> T) -> T {
        lock.lock(); defer { lock.unlock() }
        return body()
    }
}
