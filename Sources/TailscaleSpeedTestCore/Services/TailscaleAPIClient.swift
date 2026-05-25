import Foundation

public enum TailscaleAPIError: Error, Equatable, Sendable {
    case unauthorized
    case invalidResponse
    case networkError(underlying: String)
}

extension TailscaleAPIError: LocalizedError {
    public var errorDescription: String? {
        switch self {
        case .unauthorized:
            return "Unauthorized — check your API credentials or OAuth token scopes"
        case .invalidResponse:
            return "Invalid response from Tailscale API"
        case let .networkError(underlying):
            return "Network error: \(underlying)"
        }
    }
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
    func fetchDeviceRoutes(deviceID: String, apiKey: String) async throws -> DeviceRoutesResponse
}

public extension TailscaleAPIClient {
    func fetchDevices(
        tailnet: String,
        tokenProvider: TailscaleTokenProvider
    ) async throws -> [TailscaleDeviceDTO] {
        let token = try await tokenProvider.accessToken()
        return try await fetchDevices(tailnet: tailnet, apiKey: token)
    }

    func fetchDeviceRoutes(deviceID _: String, apiKey _: String) async throws -> DeviceRoutesResponse {
        throw TailscaleAPIError.networkError(underlying: "Device routes not supported by this client")
    }
}

public final class URLSessionTailscaleAPIClient: TailscaleAPIClient {
    private let session: URLSession

    public init(session: URLSession = .shared) {
        self.session = session
    }

    public func fetchDevices(tailnet: String, apiKey: String) async throws -> [TailscaleDeviceDTO] {
        let url = URL(string: "https://api.tailscale.com/api/v2/tailnet/\(tailnet)/devices")!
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
            let decoded = try JSONDecoder().decode(TailscaleDevicesResponse.self, from: data)
            return decoded.devices
        case 401:
            throw TailscaleAPIError.unauthorized
        default:
            throw TailscaleAPIError.networkError(underlying: "HTTP \(httpResponse.statusCode)")
        }
    }

    public func fetchDeviceRoutes(deviceID: String, apiKey: String) async throws -> DeviceRoutesResponse {
        let url = URL(string: "https://api.tailscale.com/api/v2/device/\(deviceID)/routes")!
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
            let decoded = try JSONDecoder().decode(DeviceRoutesResponse.self, from: data)
            return decoded
        case 401:
            throw TailscaleAPIError.unauthorized
        default:
            throw TailscaleAPIError.networkError(underlying: "HTTP \(httpResponse.statusCode)")
        }
    }
}

public final class StubTailscaleAPIClient: TailscaleAPIClient {
    public let result: Result<[TailscaleDeviceDTO], Error>
    public let routesResult: Result<DeviceRoutesResponse, Error>?

    public init(
        result: Result<[TailscaleDeviceDTO], Error>,
        routesResult: Result<DeviceRoutesResponse, Error>? = nil
    ) {
        self.result = result
        self.routesResult = routesResult
    }

    public func fetchDevices(tailnet _: String, apiKey _: String) async throws -> [TailscaleDeviceDTO] {
        try result.get()
    }

    public func fetchDeviceRoutes(deviceID _: String, apiKey _: String) async throws -> DeviceRoutesResponse {
        guard let routesResult else {
            throw TailscaleAPIError.networkError(underlying: "No routes stub configured")
        }
        return try routesResult.get()
    }
}
