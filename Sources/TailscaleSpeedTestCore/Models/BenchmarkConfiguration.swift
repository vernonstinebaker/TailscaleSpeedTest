import Foundation

public struct BenchmarkConfiguration: Codable, Equatable, Hashable, Sendable {
    public enum TargetStrategy: Codable, Equatable, Hashable, Sendable {
        case fixed(identifier: String)
        case dynamic
    }

    public var targetStrategy: TargetStrategy
    public var sampleCount: Int
    public var timeoutInterval: TimeInterval

    public init(
        targetStrategy: TargetStrategy,
        sampleCount: Int,
        timeoutInterval: TimeInterval
    ) {
        self.targetStrategy = targetStrategy
        self.sampleCount = sampleCount
        self.timeoutInterval = timeoutInterval
    }
}
