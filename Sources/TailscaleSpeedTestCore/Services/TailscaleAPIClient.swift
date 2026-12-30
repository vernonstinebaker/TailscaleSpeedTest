import Foundation

public enum TailscaleAPIError: Error, Equatable, Sendable {
    case unauthorized
    case invalidResponse
    case invalidURL(String)
    case networkError(underlying: String)
}

extension TailscaleAPIError: LocalizedError {
    public var errorDescription: String? {
        switch self {
        case .unauthorized:
            "Unauthorized — check your API credentials or OAuth token scopes"
        case .invalidResponse:
            "Invalid response from Tailscale API"
        case let .invalidURL(raw):
            "Invalid Tailscale API URL: \(raw)"
        case let .networkError(underlying):
            "Network error: \(underlying)"
        }
    }
}

private extension CharacterSet {
    static let tailscalePathSegmentAllowed: CharacterSet = {
        var allowed = CharacterSet.urlPathAllowed
        allowed.remove(charactersIn: "/?#@")
        return allowed
    }()
}

public struct TailscaleAPIConfiguration: Sendable, Equatable {
    public let tailnet: String
    public let apiKey: String

    public init(tailnet: String, apiKey: String) {
        self.tailnet = tailnet
        self.apiKey = apiKey
    }

    public func makeDevicesURL() throws -> URL {
        try Self.devicesURL(for: tailnet)
    }

    public var devicesURL: URL {
        (try? Self.devicesURL(for: tailnet)) ?? URL(fileURLWithPath: "/")
    }

    public static func devicesURL(for tailnet: String) throws -> URL {
        let encoded = tailnet.addingPercentEncoding(withAllowedCharacters: .tailscalePathSegmentAllowed) ?? ""
        let raw = "https://api.tailscale.com/api/v2/tailnet/\(encoded)/devices"
        guard !encoded.isEmpty, let url = URL(string: raw) else {
            throw TailscaleAPIError.invalidURL(raw)
        }
        return url
    }

    public static func deviceRoutesURL(for deviceID: String) throws -> URL {
        let encoded = deviceID.addingPercentEncoding(withAllowedCharacters: .tailscalePathSegmentAllowed) ?? ""
        let raw = "https://api.tailscale.com/api/v2/device/\(encoded)/routes"
        guard !encoded.isEmpty, let url = URL(string: raw) else {
            throw TailscaleAPIError.invalidURL(raw)
        }
        return url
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
        let url = try TailscaleAPIConfiguration.devicesURL(for: tailnet)
        let data = try await performGET(url: url, apiKey: apiKey)
        let decoded = try JSONDecoder().decode(TailscaleDevicesResponse.self, from: data)
        return decoded.devices
    }

    public func fetchDeviceRoutes(deviceID: String, apiKey: String) async throws -> DeviceRoutesResponse {
        let url = try TailscaleAPIConfiguration.deviceRoutesURL(for: deviceID)
        let data = try await performGET(url: url, apiKey: apiKey)
        return try JSONDecoder().decode(DeviceRoutesResponse.self, from: data)
    }

    private func performGET(url: URL, apiKey: String) async throws -> Data {
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.timeoutInterval = 20
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")

        let (data, response): (Data, URLResponse)
        do {
            (data, response) = try await session.data(for: request)
        } catch is CancellationError {
            throw CancellationError()
        } catch {
            throw TailscaleAPIError.networkError(underlying: error.localizedDescription)
        }

        guard let httpResponse = response as? HTTPURLResponse else {
            throw TailscaleAPIError.invalidResponse
        }

        switch httpResponse.statusCode {
        case 200:
            return data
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
