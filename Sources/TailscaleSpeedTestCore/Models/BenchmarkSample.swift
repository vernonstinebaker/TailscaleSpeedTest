import Foundation

public struct BenchmarkSample: Codable, Equatable, Hashable, Identifiable, Sendable {
    public enum Outcome: Codable, Equatable, Hashable, Sendable {
        case success
        case failure(reason: String)
    }

    public let id: UUID
    public let exitNodeID: ExitNodeIdentifier // periphery:ignore
    public let targetIdentifier: String // periphery:ignore
    public let startedAt: Date
    public let endedAt: Date
    public let latencyMilliseconds: Double?
    public let downloadMbps: Double?
    public let uploadMbps: Double?
    public let outcome: Outcome

    public var duration: TimeInterval {
        endedAt.timeIntervalSince(startedAt)
    }

    public init(
        id: UUID = UUID(),
        exitNodeID: ExitNodeIdentifier,
        targetIdentifier: String,
        startedAt: Date,
        endedAt: Date,
        latencyMilliseconds: Double?,
        downloadMbps: Double?,
        uploadMbps: Double?,
        outcome: Outcome
    ) {
        self.id = id
        self.exitNodeID = exitNodeID
        self.targetIdentifier = targetIdentifier
        self.startedAt = startedAt
        self.endedAt = endedAt
        self.latencyMilliseconds = latencyMilliseconds
        self.downloadMbps = downloadMbps
        self.uploadMbps = uploadMbps
        self.outcome = outcome
    }
}
