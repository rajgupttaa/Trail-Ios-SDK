import SwiftUI
import Combine
import UIKit

enum FlowOutcome { case completed, dismissed, suppressed }

@MainActor
protocol PresenterDelegate: AnyObject {
    func presenter(didEmit event: OutgoingEvent)
    func presenter(didFinish flowId: String, outcome: FlowOutcome)
}

/// Drives the currently-presented flow: which step is showing, button actions,
/// and step navigation. UI-facing state is published for the SwiftUI overlay.
@MainActor
final class Presenter: ObservableObject {
    @Published private(set) var flow: FlowConfig?
    @Published private(set) var stepIndex = 0
    let projectTheme: [String: JSONValue]
    weak var delegate: PresenterDelegate?

    init(projectTheme: [String: JSONValue]) { self.projectTheme = projectTheme }

    var currentStep: StepConfig? {
        guard let flow, stepIndex >= 0, stepIndex < flow.steps.count else { return nil }
        return flow.steps[stepIndex]
    }
    var isLast: Bool { guard let flow else { return true }; return stepIndex >= flow.steps.count - 1 }
    var progress: (Int, Int) { (stepIndex + 1, flow?.steps.count ?? 1) }

    /// Banners shouldn't block the app; modals (with a backdrop) should.
    var wantsPassthrough: Bool { currentStep?.type == .banner }

    func present(_ flow: FlowConfig) {
        self.flow = flow
        self.stepIndex = 0
        delegate?.presenter(didEmit: OutgoingEvent(type: .flowStarted, flowId: flow.id))
        emitStepViewed()
    }

    func handle(action: String, url: String?) {
        switch action {
        case "next", "complete":
            if let step = currentStep {
                delegate?.presenter(didEmit: OutgoingEvent(type: .stepCompleted, flowId: flow?.id, stepId: step.id))
            }
            if isLast || action == "complete" { finish(.completed) } else { advance() }
        case "back":
            back()
        case "url":
            if let url, let u = URL(string: url) { UIApplication.shared.open(u) }
        case "dont_show":
            finish(.suppressed)
        default: // "dismiss"
            finish(.dismissed)
        }
    }

    func dismiss() { finish(.dismissed) }

    private func advance() {
        guard let flow, stepIndex < flow.steps.count - 1 else { return finish(.completed) }
        stepIndex += 1
        emitStepViewed()
    }

    private func back() {
        guard stepIndex > 0 else { return }
        stepIndex -= 1
        emitStepViewed()
    }

    private func finish(_ outcome: FlowOutcome) {
        guard let flow else { return }
        switch outcome {
        case .completed: delegate?.presenter(didEmit: OutgoingEvent(type: .flowCompleted, flowId: flow.id))
        case .dismissed, .suppressed: delegate?.presenter(didEmit: OutgoingEvent(type: .flowDismissed, flowId: flow.id))
        }
        let finished = flow.id
        self.flow = nil
        self.stepIndex = 0
        delegate?.presenter(didFinish: finished, outcome: outcome)
    }

    private func emitStepViewed() {
        guard let step = currentStep else { return }
        delegate?.presenter(didEmit: OutgoingEvent(type: .stepViewed, flowId: flow?.id, stepId: step.id))
    }
}

/// A window that lets taps on empty space fall through to the host app while a
/// non-blocking guide (banner) is showing.
final class PassthroughWindow: UIWindow {
    var passthrough = false
    override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
        guard let hit = super.hitTest(point, with: event) else { return nil }
        if passthrough, hit == rootViewController?.view { return nil }
        return hit
    }
}

/// Owns the overlay UIWindow that floats above the app, hosting the SwiftUI
/// renderer. Created lazily on the active foreground scene.
@MainActor
final class OverlayWindowController {
    private var window: PassthroughWindow?
    private let presenter: Presenter
    private var bag = Set<AnyCancellable>()

    init(presenter: Presenter) {
        self.presenter = presenter
        // Keep the window present only while a flow is showing; sync passthrough.
        presenter.objectWillChange
            .receive(on: RunLoop.main)
            .sink { [weak self] in self?.sync() }
            .store(in: &bag)
    }

    private func sync() {
        // objectWillChange fires *before* the value updates; defer a tick.
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            if self.presenter.flow != nil { self.show() } else { self.hide() }
            self.window?.passthrough = self.presenter.wantsPassthrough
        }
    }

    private func show() {
        guard window == nil, let scene = activeScene() else {
            window?.passthrough = presenter.wantsPassthrough
            return
        }
        let w = PassthroughWindow(windowScene: scene)
        w.windowLevel = .alert + 1
        w.backgroundColor = .clear
        let host = UIHostingController(rootView: OverlayRoot(presenter: presenter))
        host.view.backgroundColor = .clear
        w.rootViewController = host
        w.isHidden = false
        window = w
    }

    private func hide() {
        window?.isHidden = true
        window = nil
    }

    private func activeScene() -> UIWindowScene? {
        UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .first { $0.activationState == .foregroundActive }
            ?? UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first
    }
}

/// Root SwiftUI view: dims the screen for modals, renders the active step.
struct OverlayRoot: View {
    @ObservedObject var presenter: Presenter

    var body: some View {
        ZStack {
            if let step = presenter.currentStep {
                let theme = WakelineTheme.resolve(project: presenter.projectTheme,
                                               flow: presenter.flow?.theme,
                                               content: step.content)
                switch step.type {
                case .banner:
                    BannerView(step: step, theme: theme, presenter: presenter)
                        .transition(.move(edge: bannerEdge(step)))
                default:
                    Color.black.opacity(theme.backdropOpacity)
                        .ignoresSafeArea()
                        .onTapGesture { if step.content.dismissible != false { presenter.dismiss() } }
                    ModalView(step: step, theme: theme, presenter: presenter)
                        .transition(.scale(scale: 0.96).combined(with: .opacity))
                }
            }
        }
        .animation(.spring(response: 0.32, dampingFraction: 0.86), value: presenter.stepIndex)
        .animation(.easeInOut(duration: 0.2), value: presenter.flow?.id)
    }

    private func bannerEdge(_ step: StepConfig) -> Edge {
        (step.content.position ?? "top").hasPrefix("bottom") ? .bottom : .top
    }
}
