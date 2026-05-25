import Foundation

public struct ExitNodeIdentifier: Codable, Equatable, Hashable, Sendable, RawRepresentable, Comparable {
    public let rawValue: String

    public init(rawValue: String) {
        self.rawValue = rawValue
    }

    public static func < (lhs: ExitNodeIdentifier, rhs: ExitNodeIdentifier) -> Bool {
        lhs.rawValue < rhs.rawValue
    }
}
