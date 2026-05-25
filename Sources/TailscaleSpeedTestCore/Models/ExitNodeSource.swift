import Foundation

public enum ExitNodeSource: Codable, Equatable, Sendable {
    case manual
    case imported(provider: String)
}
