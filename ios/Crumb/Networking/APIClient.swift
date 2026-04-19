import Foundation

/// Thin API client for the Crumb backend.
///
/// Auth is intentionally minimal — we send `X-User-Handle` with the current
/// user. Swap for Sign in with Apple + JWT when productionizing.
@MainActor
final class APIClient: ObservableObject {
    static let shared = APIClient()

    /// Set this to your local dev server (e.g. http://localhost:8000) or
    /// deployed URL. Use Info.plist `CRUMB_API_BASE` to override at build time.
    var baseURL: URL
    var currentUserHandle: String = "chefmaya"  // dev-only default

    private let session: URLSession
    private let decoder: JSONDecoder = {
        let d = JSONDecoder()
        d.keyDecodingStrategy = .useDefaultKeys
        return d
    }()

    init() {
        let override = Bundle.main.object(forInfoDictionaryKey: "CRUMB_API_BASE") as? String
        let raw = override ?? "http://localhost:8000"
        self.baseURL = URL(string: raw)!
        let cfg = URLSessionConfiguration.default
        cfg.timeoutIntervalForRequest = 30
        self.session = URLSession(configuration: cfg)
    }

    // MARK: - Feeds

    func trending(limit: Int = 20) async throws -> [Recipe] {
        try await get("/api/feed/trending?limit=\(limit)")
    }

    func topRated(limit: Int = 20) async throws -> [Recipe] {
        try await get("/api/feed/top?limit=\(limit)")
    }

    func search(_ query: String) async throws -> [Recipe] {
        let q = query.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
        return try await get("/api/search?q=\(q)")
    }

    func recipe(id: Int) async throws -> Recipe {
        try await get("/api/recipes/\(id)")
    }

    // MARK: - Reviews

    struct ReviewPayload: Encodable {
        let rating: Int
        let wouldRemake: Bool
        let workedAsWritten: Bool?
        let actualTimeMin: Int?
        let actualDifficulty: String?
        let notes: String?

        enum CodingKeys: String, CodingKey {
            case rating, notes
            case wouldRemake      = "would_remake"
            case workedAsWritten  = "worked_as_written"
            case actualTimeMin    = "actual_time_min"
            case actualDifficulty = "actual_difficulty"
        }
    }

    func postReview(recipeId: Int, payload: ReviewPayload) async throws -> Recipe {
        try await post("/api/recipes/\(recipeId)/reviews", body: payload)
    }

    // MARK: - Extract / generate

    struct ExtractRequest: Encodable { let url: String }

    func extract(url: String) async throws -> Recipe {
        try await post("/api/recipes/extract", body: ExtractRequest(url: url))
    }

    struct GenerateRequest: Encodable { let prompt: String; let servings: Int }

    func generate(prompt: String, servings: Int = 4) async throws -> Recipe {
        try await post("/api/recipes/generate", body: GenerateRequest(prompt: prompt, servings: servings))
    }

    // MARK: - Users / social

    func profile(handle: String) async throws -> UserProfile {
        try await get("/api/users/\(handle)")
    }

    struct FollowResponse: Decodable { let following: Bool }

    func toggleFollow(handle: String) async throws -> Bool {
        let res: FollowResponse = try await post("/api/users/\(handle)/follow", body: EmptyBody())
        return res.following
    }

    struct SaveResponse: Decodable { let saved: Bool }

    func toggleSave(recipeId: Int) async throws -> Bool {
        let res: SaveResponse = try await post("/api/recipes/\(recipeId)/save", body: EmptyBody())
        return res.saved
    }

    // MARK: - Transport

    private struct EmptyBody: Encodable {}

    private func get<T: Decodable>(_ path: String) async throws -> T {
        var req = URLRequest(url: baseURL.appendingPathComponent(path.trimmingPrefix("/").description))
        addAuth(&req)
        let (data, resp) = try await session.data(for: req)
        try check(resp, data: data)
        return try decoder.decode(T.self, from: data)
    }

    private func post<B: Encodable, T: Decodable>(_ path: String, body: B) async throws -> T {
        var req = URLRequest(url: baseURL.appendingPathComponent(path.trimmingPrefix("/").description))
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        let encoder = JSONEncoder()
        req.httpBody = try encoder.encode(body)
        addAuth(&req)
        let (data, resp) = try await session.data(for: req)
        try check(resp, data: data)
        return try decoder.decode(T.self, from: data)
    }

    private func addAuth(_ req: inout URLRequest) {
        req.setValue(currentUserHandle, forHTTPHeaderField: "X-User-Handle")
    }

    private func check(_ resp: URLResponse, data: Data) throws {
        guard let http = resp as? HTTPURLResponse else { return }
        guard (200..<300).contains(http.statusCode) else {
            let msg = String(data: data, encoding: .utf8) ?? "(no body)"
            throw APIError.http(status: http.statusCode, message: msg)
        }
    }
}

enum APIError: LocalizedError {
    case http(status: Int, message: String)
    var errorDescription: String? {
        switch self {
        case .http(let s, let m): return "HTTP \(s): \(m)"
        }
    }
}

private extension String {
    func trimmingPrefix(_ p: String) -> Substring {
        hasPrefix(p) ? dropFirst(p.count) : Substring(self)
    }
}
