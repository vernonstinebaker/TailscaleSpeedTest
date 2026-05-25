import Foundation

public protocol TailscaleTokenProvider: Sendable {
    func accessToken() async throws -> String
}

public struct APIKeyTokenProvider: TailscaleTokenProvider {
    private let apiKey: String

    public init(apiKey: String) {
        self.apiKey = apiKey
    }

    public func accessToken() async throws -> String {
        apiKey
    }
}

public actor OAuthTokenProvider: TailscaleTokenProvider {
    public enum OAuthError: Error, Equatable, Sendable {
        case invalidURL
        case invalidResponse
        case unauthorized
        case tokenExchangeFailed(statusCode: Int)
        case networkError(underlying: String)
    }

    private let clientID: String
    private let clientSecret: String
    private let session: URLSession
    private var cachedToken: String?
    private var expiresAt: Date?

    public init(
        clientID: String,
        clientSecret: String,
        session: URLSession = .shared
    ) {
        self.clientID = clientID
        self.clientSecret = clientSecret
        self.session = session
    }

    public func accessToken() async throws -> String {
        if let token = cachedToken, let expiresAt, expiresAt > Date().addingTimeInterval(60) {
            return token
        }
        return try await exchangeToken()
    }

    private func exchangeToken() async throws -> String {
        guard let url = URL(string: "https://api.tailscale.com/api/v2/oauth/token") else {
            throw OAuthError.invalidURL
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")

        let credentials = "\(clientID):\(clientSecret)"
        guard let credentialData = credentials.data(using: .utf8) else {
            throw OAuthError.invalidResponse
        }
        let base64Credentials = credentialData.base64EncodedString()
        request.setValue("Basic \(base64Credentials)", forHTTPHeaderField: "Authorization")

        let body = "grant_type=client_credentials"
        request.httpBody = body.data(using: .utf8)

        let (data, response): (Data, URLResponse)
        do {
            (data, response) = try await session.data(for: request)
        } catch {
            throw OAuthError.networkError(underlying: error.localizedDescription)
        }

        guard let httpResponse = response as? HTTPURLResponse else {
            throw OAuthError.invalidResponse
        }

        switch httpResponse.statusCode {
        case 200:
            let decoder = JSONDecoder()
            decoder.keyDecodingStrategy = .convertFromSnakeCase
            let tokenResponse = try decoder.decode(OAuthTokenResponse.self, from: data)
            cachedToken = tokenResponse.accessToken
            expiresAt = Date().addingTimeInterval(TimeInterval(tokenResponse.expiresIn))
            return tokenResponse.accessToken
        case 401:
            throw OAuthError.unauthorized
        default:
            throw OAuthError.tokenExchangeFailed(statusCode: httpResponse.statusCode)
        }
    }
}

struct OAuthTokenResponse: Codable {
    let accessToken: String
    let tokenType: String
    let expiresIn: Int
}
