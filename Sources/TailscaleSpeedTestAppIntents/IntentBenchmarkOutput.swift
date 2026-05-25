import AppIntents
import Foundation
import TailscaleSpeedTestCore

struct IntentBenchmarkOutput: AppEntity {
    nonisolated(unsafe) static var typeDisplayRepresentation: TypeDisplayRepresentation = "Benchmark Result"
    nonisolated(unsafe) static var defaultQuery = IntentBenchmarkOutputQuery()

    let id: String
    let nodeIdentifier: String
    let averageLatencyMs: Double?
    let averageDownloadMbps: Double?
    let averageUploadMbps: Double?
    let sampleCount: Int
    let successCount: Int
    let timestamp: Date

    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(
            title: "\(nodeIdentifier): ↓\(format(averageDownloadMbps)) ↑\(format(averageUploadMbps)) ⏱\(format(averageLatencyMs))ms" // swiftlint:disable:this line_length
        )
    }

    private func format(_ value: Double?) -> String {
        guard let value else { return "—" }
        return String(format: "%.1f", value)
    }
}

extension IntentBenchmarkOutput {
    init(from run: BenchmarkRun) {
        id = run.id.uuidString
        nodeIdentifier = run.exitNodeID.rawValue
        let agg = run.aggregate
        averageLatencyMs = agg.averageLatencyMs
        averageDownloadMbps = agg.averageDownloadMbps
        averageUploadMbps = agg.averageUploadMbps
        sampleCount = agg.sampleCount
        successCount = agg.successCount
        timestamp = run.createdAt
    }
}

struct IntentBenchmarkOutputQuery: EntityQuery {
    func entities(for _: [String]) async throws -> [IntentBenchmarkOutput] {
        []
    }

    func suggestedEntities() async throws -> [IntentBenchmarkOutput] {
        []
    }
}
