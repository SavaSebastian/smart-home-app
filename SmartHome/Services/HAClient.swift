import Foundation

/// Thin REST client for Home Assistant.
/// - `GET  /api/states`                       → all entities
/// - `POST /api/services/{domain}/{service}`  → call a service (set temperature, start vacuum, …)
///
/// WebSocket (live state streaming) is a later upgrade; REST + pull-to-refresh
/// is plenty for v0.1.
@MainActor
final class HAClient: ObservableObject {
    @Published var entities: [HAEntity] = []
    @Published var isLoading = false
    @Published var lastError: String?
    @Published var isConnected = false

    private var baseURL: URL?
    private var token: String?

    var isConfigured: Bool { baseURL != nil && token != nil }

    // MARK: - Configure

    /// Validates the credentials against the hub and, on success, keeps them.
    func connect(urlString: String, token: String) async -> Result<Void, Error> {
        var base = urlString.trimmingCharacters(in: .whitespacesAndNewlines)
        if !base.hasPrefix("http://"), !base.hasPrefix("https://") {
            base = "http://" + base
        }
        guard var url = URL(string: base) else {
            return .failure(ClientError.badURL)
        }
        if url.path.isEmpty || url.path == "/" {
            url.path = ""
        }
        // strip trailing slash
        while url.path.hasSuffix("/") { url.path.removeLast() }

        let (ok, error) = await ping(base: url, token: token)
        if ok {
            self.baseURL = url
            self.token = token
            TokenStore.save(url: base, token: token)
            await refresh()
            return .success(())
        }
        return .failure(error ?? ClientError.connectionFailed)
    }

    /// Restores saved credentials at launch.
    func restore() async {
        guard let stored = TokenStore.load(),
              let url = URL(string: stored.url) else { return }
        baseURL = url
        token = stored.token
        isConnected = true
        await refresh()
    }

    func disconnect() {
        baseURL = nil
        token = nil
        entities = []
        isConnected = false
        TokenStore.delete()
    }

    // MARK: - Fetch

    func refresh() async {
        guard let baseURL, let token else { return }
        isLoading = true
        defer { isLoading = false }

        var request = URLRequest(url: baseURL.appendingPathComponent("api/states"))
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")

        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse else {
                lastError = "Bad response"
                isConnected = false
                return
            }
            guard http.statusCode == 200 else {
                lastError = "HTTP \(http.statusCode)"
                isConnected = http.statusCode == 401 ? false : isConnected
                if http.statusCode == 401 { TokenStore.delete() }
                return
            }
            let decoded = try JSONDecoder().decode([HAEntity].self, from: data)
            entities = decoded.sorted { $0.entityId < $1.entityId }
            lastError = nil
            isConnected = true
        } catch {
            lastError = error.localizedDescription
            isConnected = false
        }
    }

    // MARK: - Services

    /// Calls a Home Assistant service, optionally scoped to one entity.
    func callService(
        domain: String,
        service: String,
        entityId: String? = nil,
        extra: [String: JSONValue] = [:]
    ) async throws {
        guard let baseURL, let token else { throw ClientError.notConfigured }

        var payload: [String: JSONValue] = ["entity_id": .string(entityId ?? "")]
        for (k, v) in extra { payload[k] = v }
        // Drop empty entity_id when not scoping to an entity
        if entityId == nil { payload.removeValue(forKey: "entity_id") }

        let body = try JSONEncoder().encode(payload)

        var request = URLRequest(
            url: baseURL.appendingPathComponent("api/services/\(domain)/\(service)")
        )
        request.httpMethod = "POST"
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = body

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            throw ClientError.serviceFailed
        }
        _ = data
        // Give HA a moment to apply the change, then re-pull state.
        try? await Task.sleep(nanoseconds: 700_000_000)
        await refresh()
    }

    // MARK: - Ping

    private func ping(base: URL, token: String) async -> (Bool, Error?) {
        var request = URLRequest(url: base.appendingPathComponent("api/"))
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.timeoutInterval = 10
        do {
            let (_, response) = try await URLSession.shared.data(for: request)
            if let http = response as? HTTPURLResponse {
                return (http.statusCode == 200, nil)
            }
            return (false, ClientError.connectionFailed)
        } catch {
            return (false, error)
        }
    }
}

enum ClientError: LocalizedError {
    case badURL
    case notConfigured
    case connectionFailed
    case serviceFailed

    var errorDescription: String? {
        switch self {
        case .badURL: return "That URL doesn't look valid."
        case .notConfigured: return "No Home Assistant connection configured."
        case .connectionFailed: return "Could not reach Home Assistant. Check the URL and that you're on the same network (or VPN)."
        case .serviceFailed: return "The service call failed."
        }
    }
}