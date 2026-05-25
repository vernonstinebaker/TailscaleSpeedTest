import Foundation

public struct BenchmarkTarget: Sendable, Equatable {
    public let url: URL
    public let identifier: String

    public init(url: URL, identifier: String) {
        self.url = url
        self.identifier = identifier
    }
}
