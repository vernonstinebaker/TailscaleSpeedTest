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
        case allRetriesExhausted(attempts: Int)
    }

    private let clientID: String
    private let clientSecret: String
    private let session: URLSession
    private let maxRetries: Int
    private let baseDelay: TimeInterval
    private var cachedToken: String?
    private var expiresAt: Date?

    public init(
        clientID: String,
        clientSecret: String,
        session: URLSession = .shared,
        maxRetries: Int = 3,
        baseDelay: TimeInterval = 1.0
    ) {
        self.clientID = clientID
        self.clientSecret = clientSecret
        self.session = session
        self.maxRetries = max(maxRetries, 0)
        self.baseDelay = baseDelay.isFinite ? max(baseDelay, 0) : 0
    }

    public func accessToken() async throws -> String {
        if let token = cachedToken, let expiresAt, expiresAt > Date().addingTimeInterval(60) {
            return token
        }
        return try await exchangeTokenWithRetry()
    }

    private func exchangeTokenWithRetry() async throws -> String {
        var lastError: Error = OAuthError.allRetriesExhausted(attempts: maxRetries + 1)

        for attempt in 0 ... maxRetries {
            try Task.checkCancellation()
            do {
                return try await exchangeToken()
            } catch OAuthError.unauthorized {
                throw OAuthError.unauthorized
            } catch is CancellationError {
                throw CancellationError()
            } catch {
                lastError = error
                if attempt < maxRetries {
                    let delay = baseDelay * pow(2.0, Double(attempt))
                    try await Task.sleep(for: .seconds(delay))
                }
            }
        }

        throw lastError
    }

    private func exchangeToken() async throws -> String {
        guard let url = URL(string: "https://api.tailscale.com/api/v2/oauth/token") else {
            throw OAuthError.invalidURL
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        request.timeoutInterval = 15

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
        } catch is CancellationError {
            throw CancellationError()
        } catch let urlError as URLError where urlError.code == .cancelled {
            throw CancellationError()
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

extension OAuthTokenProvider.OAuthError: LocalizedError {
    public var errorDescription: String? {
        switch self {
        case .invalidURL:
            "Invalid OAuth token endpoint URL"
        case .invalidResponse:
            "Invalid response from OAuth token endpoint"
        case .unauthorized:
            "OAuth client credentials are invalid or expired"
        case let .tokenExchangeFailed(statusCode):
            "OAuth token exchange failed with HTTP \(statusCode)"
        case let .networkError(underlying):
            "Network error during OAuth token exchange: \(underlying)"
        case let .allRetriesExhausted(attempts):
            "OAuth token exchange failed after \(attempts) attempts"
        }
    }
}

struct OAuthTokenResponse: Codable {
    let accessToken: String
    let tokenType: String // periphery:ignore
    let expiresIn: Int
}
