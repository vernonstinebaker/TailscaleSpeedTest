import Foundation

public struct BenchmarkConfiguration: Codable, Equatable, Sendable {
    public enum TargetStrategy: Codable, Equatable, Sendable {
        case fixed(identifier: String)
        case dynamic
    }

    public var targetStrategy: TargetStrategy
    public var sampleCount: Int
    public var timeoutInterval: TimeInterval
    public var note: String?

    public init(
        targetStrategy: TargetStrategy,
        sampleCount: Int,
        timeoutInterval: TimeInterval,
        note: String? = nil
    ) {
        self.targetStrategy = targetStrategy
        self.sampleCount = sampleCount
        self.timeoutInterval = timeoutInterval
        self.note = note
    }
}
