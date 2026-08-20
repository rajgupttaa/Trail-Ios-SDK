import Foundation

/// Buffers analytics events and flushes them in batches — on size, on a timer,
/// and when the app backgrounds. Thread-safe via a serial queue.
final class EventQueue {
    private let api: WakelineAPI
    private let store: UserStore
    private let lock = DispatchQueue(label: "io.wakeline.eventqueue")
    private var buffer: [OutgoingEvent] = []
    private var timer: DispatchSourceTimer?

    private let maxBatch = 50
    private let flushInterval: TimeInterval = 5

    init(api: WakelineAPI, store: UserStore) {
        self.api = api
        self.store = store
        startTimer()
    }

    func enqueue(_ event: OutgoingEvent) {
        lock.async {
            self.buffer.append(event)
            if self.buffer.count >= self.maxBatch { self.flushLocked() }
        }
    }

    func flush() {
        lock.async { self.flushLocked() }
    }

    private func flushLocked() {
        guard !buffer.isEmpty else { return }
        let batch = buffer
        buffer.removeAll()
        // Always attach the *current* identity so trait updates propagate.
        api.sendEvents(batch, externalId: store.externalId, traits: store.traits)
    }

    private func startTimer() {
        let t = DispatchSource.makeTimerSource(queue: lock)
        t.schedule(deadline: .now() + flushInterval, repeating: flushInterval)
        t.setEventHandler { [weak self] in self?.flushLocked() }
        t.resume()
        timer = t
    }

    deinit { timer?.cancel(); flushLocked() }
}
