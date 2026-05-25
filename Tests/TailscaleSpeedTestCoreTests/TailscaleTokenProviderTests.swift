import Foundation
@testable import TailscaleSpeedTestCore
import Testing

// MARK: - Test Helpers

private final class StubURLProtocol: URLProtocol {
    nonisolated(unsafe) static var handler: (@Sendable (URLRequest) -> (Data, HTTPURLResponse))?
    nonisolated(unsafe) static var error: Error?
    nonisolated(unsafe) static var exchangeCount = 0
    nonisolated(unsafe) static var failFirstAttempts = 0

    override static func canInit(with _: URLRequest) -> Bool {
        true
    }

    override static func canonicalRequest(for request: URLRequest) -> URLRequest {
        request
    }

    override func startLoading() {
        Self.exchangeCount += 1
        if Self.exchangeCount <= Self.failFirstAttempts {
            let nsError = Self.error ?? URLError(.networkConnectionLost)
            client?.urlProtocol(self, didFailWithError: nsError)
            return
        }
        guard let handler = Self.handler else {
            client?.urlProtocolDidFinishLoading(self)
            return
        }
        let (data, response) = handler(request)
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: data)
        client?.urlProtocolDidFinishLoading(self)
    }

    override func stopLoading() {}
}

private var stubSession: URLSession {
    let config = URLSessionConfiguration.ephemeral
    config.protocolClasses = [StubURLProtocol.self]
    return URLSession(configuration: config)
}

// swiftlint:disable:next type_body_length
@Suite(.serialized) struct TailscaleTokenProviderTests {
    // MARK: - APIKeyTokenProvider Tests

    @Test
    func apiKeyProviderReturnsKey() async throws {
        let provider = APIKeyTokenProvider(apiKey: "tskey-api-xxxxx")
        let token = try await provider.accessToken()
        #expect(token == "tskey-api-xxxxx")
    }

    @Test
    func apiKeyProviderReturnsEmptyKey() async throws {
        let provider = APIKeyTokenProvider(apiKey: "")
        let token = try await provider.accessToken()
        #expect(token == "")
    }

    @Test
    func apiKeyProviderReturnsMultipleTimes() async throws {
        let provider = APIKeyTokenProvider(apiKey: "tskey-test-123")
        let token1 = try await provider.accessToken()
        let token2 = try await provider.accessToken()
        #expect(token1 == token2)
    }

    // MARK: - TailscaleAPIClient + TokenProvider Integration

    @Test
    func apiClientWithAPIKeyProviderDelegatesToProtocol() async throws {
        let expected = [
            TailscaleDeviceDTO(id: "1", nodeId: "n1", name: "node1.ts.net", hostname: "node1"),
        ]
        let client = StubTailscaleAPIClient(result: .success(expected))
        let provider = APIKeyTokenProvider(apiKey: "tskey-test")
        let devices = try await client.fetchDevices(tailnet: "test.ts.net", tokenProvider: provider)
        #expect(devices.count == 1)
    }

    @Test
    func apiClientWithProviderPassesTokenToProtocol() async throws {
        let client = StubTailscaleAPIClient(result: .success([]))
        let provider = APIKeyTokenProvider(apiKey: "tskey-sentinel")
        _ = try await client.fetchDevices(tailnet: "test.ts.net", tokenProvider: provider)
    }

    // MARK: - OAuthTokenProvider Tests

    @Test
    func oAuthProviderUnauthorizedOnBadCredentials() async throws {
        defer {
            StubURLProtocol.handler = nil
            StubURLProtocol.error = nil
            StubURLProtocol.exchangeCount = 0
            StubURLProtocol.failFirstAttempts = 0
        }
        StubURLProtocol.handler = { _ in
            let data = Data("""
            {"error":"invalid_client"}
            """.utf8)
            let response = HTTPURLResponse(
                url: URL(string: "https://api.tailscale.com/api/v2/oauth/token")!,
                statusCode: 401,
                httpVersion: nil,
                headerFields: nil
            )!
            return (data, response)
        }

        let provider = OAuthTokenProvider(
            clientID: "bad-client",
            clientSecret: "bad-secret",
            session: stubSession
        )

        do {
            _ = try await provider.accessToken()
            Issue.record("Expected unauthorized error")
        } catch let error as OAuthTokenProvider.OAuthError {
            #expect(error == .unauthorized)
        }
    }

    @Test
    func oAuthProviderReturnsTokenOnSuccess() async throws {
        defer {
            StubURLProtocol.handler = nil
            StubURLProtocol.error = nil
            StubURLProtocol.exchangeCount = 0
            StubURLProtocol.failFirstAttempts = 0
        }
        StubURLProtocol.handler = { _ in
            let data = Data("""
            {"access_token":"tskey-oauth-scoped","token_type":"bearer","expires_in":3600}
            """.utf8)
            let response = HTTPURLResponse(
                url: URL(string: "https://api.tailscale.com/api/v2/oauth/token")!,
                statusCode: 200,
                httpVersion: nil,
                headerFields: nil
            )!
            return (data, response)
        }

        let provider = OAuthTokenProvider(
            clientID: "valid-client",
            clientSecret: "valid-secret",
            session: stubSession
        )

        let token = try await provider.accessToken()
        #expect(token == "tskey-oauth-scoped")
    }

    @Test
    func oAuthProviderCachesTokenAndDoesNotReExchange() async throws {
        defer {
            StubURLProtocol.handler = nil
            StubURLProtocol.error = nil
            StubURLProtocol.exchangeCount = 0
            StubURLProtocol.failFirstAttempts = 0
        }
        StubURLProtocol.handler = { _ in
            let data = Data("""
            {"access_token":"tskey-cached","token_type":"bearer","expires_in":3600}
            """.utf8)
            let response = HTTPURLResponse(
                url: URL(string: "https://api.tailscale.com/api/v2/oauth/token")!,
                statusCode: 200,
                httpVersion: nil,
                headerFields: nil
            )!
            return (data, response)
        }

        let provider = OAuthTokenProvider(
            clientID: "cached-client",
            clientSecret: "cached-secret",
            session: stubSession
        )

        let token1 = try await provider.accessToken()
        let token2 = try await provider.accessToken()
        #expect(token1 == token2)
        #expect(StubURLProtocol.exchangeCount == 1)
    }

    @Test
    func oAuthProviderNetworkErrorPropagates() async throws {
        defer {
            StubURLProtocol.handler = nil
            StubURLProtocol.error = nil
            StubURLProtocol.exchangeCount = 0
            StubURLProtocol.failFirstAttempts = 0
        }
        StubURLProtocol.failFirstAttempts = 1
        StubURLProtocol.error = URLError(.notConnectedToInternet)

        let provider = OAuthTokenProvider(
            clientID: "client",
            clientSecret: "secret",
            session: stubSession,
            maxRetries: 0,
            baseDelay: 0.01
        )

        do {
            _ = try await provider.accessToken()
            Issue.record("Expected network error")
        } catch let error as OAuthTokenProvider.OAuthError {
            if case .networkError = error {
                // expected
            } else {
                Issue.record("Expected networkError, got \(error)")
            }
        }
    }

    @Test
    func oAuthProviderBadServerResponse() async throws {
        defer {
            StubURLProtocol.handler = nil
            StubURLProtocol.error = nil
            StubURLProtocol.exchangeCount = 0
            StubURLProtocol.failFirstAttempts = 0
        }
        StubURLProtocol.handler = { _ in
            let data = Data()
            let response = HTTPURLResponse(
                url: URL(string: "https://api.tailscale.com/api/v2/oauth/token")!,
                statusCode: 500,
                httpVersion: nil,
                headerFields: nil
            )!
            return (data, response)
        }

        let provider = OAuthTokenProvider(
            clientID: "client",
            clientSecret: "secret",
            session: stubSession
        )

        do {
            _ = try await provider.accessToken()
            Issue.record("Expected token exchange error")
        } catch let error as OAuthTokenProvider.OAuthError {
            #expect(error == .tokenExchangeFailed(statusCode: 500))
        }
    }

    // MARK: - Retry Tests

    @Test
    func oAuthProviderRetriesOnNetworkError() async throws {
        defer {
            StubURLProtocol.handler = nil
            StubURLProtocol.error = nil
            StubURLProtocol.exchangeCount = 0
            StubURLProtocol.failFirstAttempts = 0
        }
        StubURLProtocol.handler = { _ in
            let data = Data()
            let response = HTTPURLResponse(
                url: URL(string: "https://api.tailscale.com/api/v2/oauth/token")!,
                statusCode: 200,
                httpVersion: nil,
                headerFields: nil
            )!
            return (data, response)
        }
        StubURLProtocol.failFirstAttempts = 3

        let provider = OAuthTokenProvider(
            clientID: "client",
            clientSecret: "secret",
            session: stubSession,
            maxRetries: 2,
            baseDelay: 0.01
        )

        do {
            _ = try await provider.accessToken()
            Issue.record("Expected network error after retries exhausted")
        } catch let error as OAuthTokenProvider.OAuthError {
            if case .networkError = error {
                // expected — retries exhausted, last error propagated
            } else {
                Issue.record("Expected networkError, got \(error)")
            }
        }
    }

    @Test
    func oAuthProviderSucceedsAfterRetry() async throws {
        defer {
            StubURLProtocol.handler = nil
            StubURLProtocol.error = nil
            StubURLProtocol.exchangeCount = 0
            StubURLProtocol.failFirstAttempts = 0
        }
        StubURLProtocol.handler = { _ in
            let data = Data("""
            {"access_token":"tskey-after-retry","token_type":"bearer","expires_in":3600}
            """.utf8)
            let response = HTTPURLResponse(
                url: URL(string: "https://api.tailscale.com/api/v2/oauth/token")!,
                statusCode: 200,
                httpVersion: nil,
                headerFields: nil
            )!
            return (data, response)
        }
        StubURLProtocol.failFirstAttempts = 1

        let provider = OAuthTokenProvider(
            clientID: "client",
            clientSecret: "secret",
            session: stubSession,
            maxRetries: 2,
            baseDelay: 0.01
        )

        let token = try await provider.accessToken()
        #expect(token == "tskey-after-retry")
    }

    @Test
    func oAuthProviderDoesNotRetryOnUnauthorized() async throws {
        defer {
            StubURLProtocol.handler = nil
            StubURLProtocol.error = nil
            StubURLProtocol.exchangeCount = 0
            StubURLProtocol.failFirstAttempts = 0
        }
        StubURLProtocol.handler = { _ in
            let data = Data("""
            {"error":"invalid_client"}
            """.utf8)
            let response = HTTPURLResponse(
                url: URL(string: "https://api.tailscale.com/api/v2/oauth/token")!,
                statusCode: 401,
                httpVersion: nil,
                headerFields: nil
            )!
            return (data, response)
        }

        let provider = OAuthTokenProvider(
            clientID: "bad-client",
            clientSecret: "bad-secret",
            session: stubSession,
            maxRetries: 3,
            baseDelay: 0.01
        )

        do {
            _ = try await provider.accessToken()
            Issue.record("Expected unauthorized")
        } catch let error as OAuthTokenProvider.OAuthError {
            #expect(error == .unauthorized)
        }
        #expect(StubURLProtocol.exchangeCount == 1)
    }
}
