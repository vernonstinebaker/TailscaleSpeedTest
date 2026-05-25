import Foundation

public struct TailscaleDevicesResponse: Codable, Sendable {
    public let devices: [TailscaleDeviceDTO]
}

public struct DeviceRoutesResponse: Codable, Sendable {
    public let advertisedRoutes: [String]
    public let enabledRoutes: [String]

    public init(advertisedRoutes: [String], enabledRoutes: [String]) {
        self.advertisedRoutes = advertisedRoutes
        self.enabledRoutes = enabledRoutes
    }
}

public struct TailscaleDeviceDTO: Codable, Sendable, Equatable {
    public let id: String
    public let nodeId: String?
    public let name: String?
    public let hostname: String?
    public let addresses: [String]?
    public let tags: [String]?
    public let os: String?
    public let user: String?
    public let advertisedRoutes: [String]?
    public let enabledRoutes: [String]?
    public let isExternal: Bool?
    public let authorized: Bool?
    public let lastSeen: String? // periphery:ignore
    public let created: String? // periphery:ignore

    public init(
        id: String,
        nodeId: String? = nil,
        name: String? = nil,
        hostname: String? = nil,
        addresses: [String]? = nil,
        tags: [String]? = nil,
        os: String? = nil,
        user: String? = nil,
        advertisedRoutes: [String]? = nil,
        enabledRoutes: [String]? = nil,
        isExternal: Bool? = nil,
        authorized: Bool? = nil,
        lastSeen: String? = nil,
        created: String? = nil
    ) {
        self.id = id
        self.nodeId = nodeId
        self.name = name
        self.hostname = hostname
        self.addresses = addresses
        self.tags = tags
        self.os = os
        self.user = user
        self.advertisedRoutes = advertisedRoutes
        self.enabledRoutes = enabledRoutes
        self.isExternal = isExternal
        self.authorized = authorized
        self.lastSeen = lastSeen
        self.created = created
    }
}
