import Foundation

public struct BenchmarkBatch: Codable, Equatable, Hashable, Identifiable, Sendable {
    public let id: UUID
    public let createdAt: Date
    public let testServer: String
    public let configuration: BenchmarkConfiguration
    public let runs: [BenchmarkRun]
    /// Maps ExitNodeIdentifier.rawValue → display name (stored locally to avoid round trips).
    public let nodeNames: [String: String]

    public var exitNodeIDs: [ExitNodeIdentifier] {
        runs.map(\.exitNodeID)
    }

    public func displayName(for nodeID: ExitNodeIdentifier) -> String {
        nodeNames[nodeID.rawValue] ?? nodeID.rawValue
    }

    public var aggregate: BenchmarkBatchAggregate {
        BenchmarkBatchAggregate(batch: self)
    }

    public init(
        id: UUID = UUID(),
        createdAt: Date = Date(),
        testServer: String,
        configuration: BenchmarkConfiguration,
        runs: [BenchmarkRun],
        nodeNames: [String: String] = [:]
    ) {
        self.id = id
        self.createdAt = createdAt
        self.testServer = testServer
        self.configuration = configuration
        self.runs = runs
        self.nodeNames = nodeNames
    }
}
