import Foundation

public struct ExitNodeCapability: Codable, Equatable, Hashable, Sendable {
    public var isExitNode: Bool
    public var isSubnetRouter: Bool

    public init(isExitNode: Bool = false, isSubnetRouter: Bool = false) {
        self.isExitNode = isExitNode
        self.isSubnetRouter = isSubnetRouter
    }
}
