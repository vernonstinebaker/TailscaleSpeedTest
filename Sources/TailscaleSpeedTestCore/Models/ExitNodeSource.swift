import Foundation

public enum ExitNodeSource: Codable, Equatable, Hashable, Sendable {
    case manual
    case imported(provider: String)
}
