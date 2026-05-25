import Foundation

public struct ExitNode: Codable, Equatable, Hashable, Identifiable, Comparable, Sendable {
    public let id: ExitNodeIdentifier
    public var displayName: String
    public var tailscaleDeviceName: String?
    public var tailscaleIP: String?
    public var region: String?
    public var note: String?
    public var source: ExitNodeSource
    public var capability: ExitNodeCapability
    public var createdAt: Date // periphery:ignore
    public var updatedAt: Date

    public init(
        id: ExitNodeIdentifier,
        displayName: String,
        tailscaleDeviceName: String? = nil,
        tailscaleIP: String? = nil,
        region: String? = nil,
        note: String? = nil,
        source: ExitNodeSource,
        capability: ExitNodeCapability = ExitNodeCapability(),
        createdAt: Date,
        updatedAt: Date
    ) {
        self.id = id
        self.displayName = displayName
        self.tailscaleDeviceName = tailscaleDeviceName
        self.tailscaleIP = tailscaleIP
        self.region = region
        self.note = note
        self.source = source
        self.capability = capability
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    public static func < (lhs: ExitNode, rhs: ExitNode) -> Bool {
        lhs.displayName.localizedCompare(rhs.displayName) == .orderedAscending
    }
}
