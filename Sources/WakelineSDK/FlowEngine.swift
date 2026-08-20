import Foundation

/// The brain: given the fetched flows + the current user, decides which guide to
/// show on each trigger, respects frequency caps, drives presentation, and turns
/// presentation callbacks into analytics events + cross-device state writes.
@MainActor
final class FlowEngine: PresenterDelegate {
    private let api: WakelineAPI
    private let store: UserStore
    private let frequency: FrequencyStore
    private let events: EventQueue
    private let presenter: Presenter
    private let overlay: OverlayWindowController

    private(set) var flows: [FlowConfig] = []
    private var currentScreen: String?

    init(api: WakelineAPI, store: UserStore, frequency: FrequencyStore,
         events: EventQueue, projectTheme: [String: JSONValue]) {
        self.api = api
        self.store = store
        self.frequency = frequency
        self.events = events
        self.presenter = Presenter(projectTheme: projectTheme)
        self.overlay = OverlayWindowController(presenter: presenter)
        self.presenter.delegate = self
    }

    func setFlows(_ flows: [FlowConfig]) {
        self.flows = flows
    }

    // MARK: - Triggers

    /// page_load + url_match evaluation for the current screen.
    func evaluateAuto() {
        guard presenter.flow == nil else { return }
        for flow in flows where flow.trigger.kind == "page_load" || flow.trigger.kind == "url_match" {
            if eligible(flow), Targeting2.triggerFires(flow.trigger, screen: currentScreen) {
                present(flow); return
            }
        }
    }

    func screen(_ name: String) {
        currentScreen = name
        evaluateAuto()
    }

    /// Custom event: forward as analytics + fire any event-triggered flows.
    func event(_ name: String, props: [String: JSONValue]?) {
        events.enqueue(OutgoingEvent(type: .custom, name: name, props: props))
        guard presenter.flow == nil else { return }
        for flow in flows where flow.trigger.kind == "event" && flow.trigger.eventName == name {
            if eligible(flow) { present(flow); return }
        }
    }

    /// Manual: present a specific flow regardless of trigger/frequency.
    func show(flowId: String) {
        guard presenter.flow == nil, let flow = flows.first(where: { $0.id == flowId }) else { return }
        present(flow)
    }

    // MARK: - Eligibility / presentation

    private func eligible(_ flow: FlowConfig) -> Bool {
        guard presenter.flow == nil else { return false }
        guard frequency.canShow(flow) else { return false }
        return Targeting2.matches(flow.targeting, isLoggedIn: store.isLoggedIn, traits: store.traits)
    }

    private func present(_ flow: FlowConfig) {
        frequency.markShown(flow.id)
        presenter.present(flow)
    }

    // MARK: - PresenterDelegate

    func presenter(didEmit event: OutgoingEvent) {
        events.enqueue(event)
    }

    func presenter(didFinish flowId: String, outcome: FlowOutcome) {
        let state: String
        switch outcome {
        case .completed: frequency.markCompleted(flowId); state = "completed"
        case .dismissed: frequency.markDismissed(flowId); state = "dismissed"
        case .suppressed: frequency.markSuppressed(flowId); state = "suppressed"
        }
        if let ext = store.externalId {
            api.recordUserState(externalId: ext, flowId: flowId, state: state)
        }
    }
}
