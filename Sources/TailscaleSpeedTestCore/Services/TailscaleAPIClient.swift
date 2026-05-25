import Foundation

public enum TailscaleAPIError: Error, Equatable, Sendable {
    case invalidURL
    case invalidResponse
    case httpError(statusCode: Int)
    case unauthorized
    case rateLimited
    case decodingFailed
    case networkError(underlying: String)
}

public struct TailscaleAPIConfiguration: Sendable, Equatable {
    public let tailnet: String
    public let apiKey: String

    public init(tailnet: String, apiKey: String) {
        self.tailnet = tailnet
        self.apiKey = apiKey
    }

    public var devicesURL: URL {
        URL(string: "https://api.tailscale.com/api/v2/tailnet/\(tailnet)/devices")!
    }
}

public protocol TailscaleAPIClient: Sendable {
    func fetchDevices(tailnet: String, apiKey: String) async throws -> [TailscaleDeviceDTO]
}

public actor URLSessionTailscaleAPIClient: TailscaleAPIClient {
    private let session: URLSession

    public init(session: URLSession = .shared) {
        self.session = session
    }

    public func fetchDevices(tailnet: String, apiKey: String) async throws -> [TailscaleDeviceDTO] {
        guard let url = URL(string: "https://api.tailscale.com/api/v2/tailnet/\(tailnet)/devices") else {
            throw TailscaleAPIError.invalidURL
        }
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")

        let (data, response): (Data, URLResponse)
        do {
            (data, response) = try await session.data(for: request)
        } catch {
            throw TailscaleAPIError.networkError(underlying: error.localizedDescription)
        }

        guard let httpResponse = response as? HTTPURLResponse else {
            throw TailscaleAPIError.invalidResponse
        }

        switch httpResponse.statusCode {
        case 200:
            do {
                let decoded = try JSONDecoder().decode(TailscaleDevicesResponse.self, from: data)
                return decoded.devices
            } catch {
                throw TailscaleAPIError.decodingFailed
            }
        case 401:
            throw TailscaleAPIError.unauthorized
        case 429:
            throw TailscaleAPIError.rateLimited
        default:
            throw TailscaleAPIError.httpError(statusCode: httpResponse.statusCode)
        }
    }
}

public extension TailscaleAPIClient {
    func fetchDevices(
        tailnet: String,
        tokenProvider: TailscaleTokenProvider
    ) async throws -> [TailscaleDeviceDTO] {
        let token = try await tokenProvider.accessToken()
        return try await fetchDevices(tailnet: tailnet, apiKey: token)
    }
}

public final class StubTailscaleAPIClient: TailscaleAPIClient {
    public let result: Result<[TailscaleDeviceDTO], Error>

    public init(result: Result<[TailscaleDeviceDTO], Error>) {
        self.result = result
    }

    public func fetchDevices(tailnet _: String, apiKey _: String) async throws -> [TailscaleDeviceDTO] {
        try result.get()
    }
}
