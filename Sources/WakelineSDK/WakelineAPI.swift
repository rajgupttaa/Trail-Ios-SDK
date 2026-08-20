import Foundation

/// Networking against the same public endpoints as the web SDK. All calls fail
/// silently (return nil / no-op) so Wakeline never breaks the host app.
struct WakelineAPI {
    let host: String   // e.g. https://app.usewakeline.io  (no trailing slash)
    let key: String
    let session: URLSession

    init(host: String, key: String, session: URLSession = .shared) {
        self.host = host.hasSuffix("/") ? String(host.dropLast()) : host
        self.key = key
        self.session = session
    }

    /// GET /api/sdk/flows — published flows + project theme + replay settings.
    func fetchConfig() async -> SdkConfigResponse? {
        guard let url = URL(string: "\(host)/api/sdk/flows?key=\(esc(key))") else { return nil }
        do {
            let (data, resp) = try await session.data(from: url)
            guard (resp as? HTTPURLResponse)?.statusCode == 200 else { return nil }
            return try JSONDecoder().decode(SdkConfigResponse.self, from: data)
        } catch {
            return nil
        }
    }

    /// GET /api/sdk/state — per-user cross-device frequency/suppression + items.
    func fetchUserState(externalId: String) async -> UserState? {
        guard let url = URL(string: "\(host)/api/sdk/state?key=\(esc(key))&externalId=\(esc(externalId))") else { return nil }
        do {
            let (data, resp) = try await session.data(from: url)
            guard (resp as? HTTPURLResponse)?.statusCode == 200 else { return nil }
            return try JSONDecoder().decode(UserState.self, from: data)
        } catch {
            return nil
        }
    }

    /// POST /api/ingest — a batch of analytics events (+ identity for trait sync).
    func sendEvents(_ events: [OutgoingEvent], externalId: String?, traits: [String: JSONValue]) {
        guard !events.isEmpty, let url = URL(string: "\(host)/api/ingest") else { return }
        var user: IngestUser?
        if let externalId { user = IngestUser(externalId: externalId, traits: traits) }
        let body = IngestBody(key: key, user: user, events: events)
        post(url, body)
    }

    /// POST /api/sdk/state — record a flow-level state for cross-device sync.
    func recordUserState(externalId: String, flowId: String, state: String) {
        guard let url = URL(string: "\(host)/api/sdk/state") else { return }
        post(url, StatePost(key: key, externalId: externalId, flowId: flowId, state: state, itemId: nil))
    }

    /// POST /api/sdk/state — record a completed checklist item.
    func recordUserItem(externalId: String, flowId: String, itemId: String) {
        guard let url = URL(string: "\(host)/api/sdk/state") else { return }
        post(url, StatePost(key: key, externalId: externalId, flowId: flowId, state: nil, itemId: itemId))
    }

    // MARK: - helpers

    private func post<T: Encodable>(_ url: URL, _ body: T) {
        guard let data = try? JSONEncoder().encode(body) else { return }
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "content-type")
        req.httpBody = data
        session.dataTask(with: req).resume()
    }

    private func esc(_ s: String) -> String {
        s.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? s
    }
}

private struct IngestUser: Encodable {
    let externalId: String
    let traits: [String: JSONValue]
}

private struct IngestBody: Encodable {
    let key: String
    let user: IngestUser?
    let events: [OutgoingEvent]
}

private struct StatePost: Encodable {
    let key: String
    let externalId: String
    let flowId: String
    let state: String?
    let itemId: String?
}
