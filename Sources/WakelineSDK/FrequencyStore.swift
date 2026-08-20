import Foundation

/// Tracks which flows a user has seen / completed / dismissed so frequency caps
/// are respected (ONCE / EVERY_VISIT / UNTIL_DONE), plus "don't show again".
/// Persisted locally; can be seeded from the server's cross-device state.
final class FrequencyStore {
    private let defaults: UserDefaults
    private let key = "wakeline.flowState"

    // flowId -> "completed" | "dismissed" | "suppressed" | "seen"
    private var state: [String: String]
    // flows shown in this process launch (for EVERY_VISIT within a session).
    private var shownThisLaunch: Set<String> = []

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        if let data = defaults.data(forKey: key),
           let decoded = try? JSONDecoder().decode([String: String].self, from: data) {
            state = decoded
        } else {
            state = [:]
        }
    }

    /// Seed flow-level state from the server (cross-device), without clobbering
    /// stronger local states.
    func seed(_ serverState: [String: String]) {
        for (flowId, s) in serverState where state[flowId] == nil { state[flowId] = s }
        persist()
    }

    /// Whether a flow may show right now under its frequency rule.
    func canShow(_ flow: FlowConfig) -> Bool {
        let s = state[flow.id]
        if s == "suppressed" { return false } // "don't show again"
        switch flow.frequency {
        case .once:
            return s == nil || s == "seen" ? s == nil : false
        case .untilDone:
            return s != "completed"
        case .everyVisit:
            return !shownThisLaunch.contains(flow.id)
        }
    }

    func markShown(_ flowId: String) {
        shownThisLaunch.insert(flowId)
        if state[flowId] == nil { state[flowId] = "seen"; persist() }
    }

    func markCompleted(_ flowId: String) { set(flowId, "completed") }
    func markDismissed(_ flowId: String) { set(flowId, "dismissed") }
    func markSuppressed(_ flowId: String) { set(flowId, "suppressed") }

    private func set(_ flowId: String, _ value: String) {
        state[flowId] = value
        persist()
    }

    private func persist() {
        if let data = try? JSONEncoder().encode(state) {
            defaults.set(data, forKey: key)
        }
    }
}
