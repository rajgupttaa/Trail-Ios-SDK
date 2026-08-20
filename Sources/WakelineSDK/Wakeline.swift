import Foundation
import UIKit

/// Wakeline — native in-app onboarding for iOS.
///
/// ```swift
/// Wakeline.shared.start(apiKey: "trl_pub_…", host: "https://app.usewakeline.io")
/// Wakeline.shared.identify("user_42", traits: ["name": "Ellen Ripley", "plan": "pro"])
/// Wakeline.shared.screen("home")          // fires url_match-triggered guides
/// Wakeline.shared.track("clicked_upgrade") // fires event-triggered guides
/// Wakeline.shared.show("flow_id")          // present a specific guide on demand
/// Wakeline.shared.reset()                  // on logout
/// ```
///
/// Every call is safe to make before `start` completes and never throws — Wakeline
/// fails silently so it can't break the host app.
public final class Wakeline {
    public static let shared = Wakeline()
    private init() {}

    private var api: WakelineAPI?
    private var store: UserStore?
    private var events: EventQueue?
    private var frequency: FrequencyStore?
    private var engine: FlowEngine?
    private var started = false

    /// Initialize Wakeline and fetch this project's published guides.
    /// - Parameters:
    ///   - apiKey: your publishable key (`trl_pub_…`).
    ///   - host: the Wakeline API host, e.g. `https://app.usewakeline.io`.
    public func start(apiKey: String, host: String) {
        guard !started else { return }
        started = true

        let store = UserStore()
        let api = WakelineAPI(host: host, key: apiKey)
        let events = EventQueue(api: api, store: store)
        let frequency = FrequencyStore()
        self.store = store
        self.api = api
        self.events = events
        self.frequency = frequency

        observeLifecycle()

        Task { @MainActor in
            let config = await api.fetchConfig()
            let theme = config?.project.theme ?? [:]
            let engine = FlowEngine(api: api, store: store, frequency: frequency,
                                    events: events, projectTheme: theme)
            engine.setFlows(config?.flows ?? [])
            self.engine = engine

            if store.isLoggedIn, let ext = store.externalId,
               let st = await api.fetchUserState(externalId: ext) {
                frequency.seed(st.state)
            }
            engine.evaluateAuto() // page_load guides
        }
    }

    /// Identify the logged-in user (+ optional traits to target on). Pass a
    /// `name`/`email` and the dashboard shows that person across replay,
    /// responses, and analytics.
    public func identify(_ id: String, traits: [String: Any] = [:]) {
        store?.identify(id, traits: traits.toJSONValues())
        Task { @MainActor in
            if let api = self.api, let st = await api.fetchUserState(externalId: id) {
                self.frequency?.seed(st.state)
            }
            self.engine?.evaluateAuto()
        }
        events?.flush() // push the new identity/traits promptly
    }

    /// Track a custom event — recorded for analytics, and fires any
    /// event-triggered guides whose trigger name matches.
    public func track(_ event: String, properties: [String: Any] = [:]) {
        let props = properties.isEmpty ? nil : properties.toJSONValues()
        Task { @MainActor in self.engine?.event(event, props: props) }
    }

    /// Tell Wakeline which screen the user is on — fires url_match-triggered guides
    /// (the native analogue of a web page navigation).
    public func screen(_ name: String) {
        Task { @MainActor in self.engine?.screen(name) }
    }

    /// Present a specific guide on demand, regardless of its trigger/frequency.
    public func show(_ flowId: String) {
        Task { @MainActor in self.engine?.show(flowId: flowId) }
    }

    /// Flush any queued analytics immediately.
    public func flush() { events?.flush() }

    /// Forget the current user (call on logout). Frequency caps reset to anon.
    public func reset() {
        store?.reset()
        events?.flush()
    }

    // MARK: - internals

    private func observeLifecycle() {
        NotificationCenter.default.addObserver(
            forName: UIApplication.didEnterBackgroundNotification, object: nil, queue: nil
        ) { [weak self] _ in self?.events?.flush() }
    }
}
