import Foundation

public struct BenchmarkRun: Codable, Equatable, Hashable, Identifiable, Sendable {
    public enum VerificationState: Codable, Equatable, Hashable, Sendable {
        case verified
        case unverified(reason: String)
        case unknown
    }

    public let id: UUID
    public let exitNodeID: ExitNodeIdentifier
    public let configuration: BenchmarkConfiguration
    public let samples: [BenchmarkSample]
    public let verificationState: VerificationState
    public let createdAt: Date

    public var aggregate: BenchmarkAggregate {
        BenchmarkAggregate(samples: samples)
    }

    public init(
        id: UUID = UUID(),
        exitNodeID: ExitNodeIdentifier,
        configuration: BenchmarkConfiguration,
        samples: [BenchmarkSample],
        verificationState: VerificationState,
        createdAt: Date
    ) {
        self.id = id
        self.exitNodeID = exitNodeID
        self.configuration = configuration
        self.samples = samples
        self.verificationState = verificationState
        self.createdAt = createdAt
    }
}
