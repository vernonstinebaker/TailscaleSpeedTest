import AppIntents
import Foundation
import TailscaleSpeedTestCore

struct IntentBenchmarkOutput: AppEntity {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Benchmark Result"
    static let defaultQuery = IntentBenchmarkOutputQuery()

    let id: String
    let nodeIdentifier: String
    let averageLatencyMs: Double?
    let averageDownloadMbps: Double?
    let averageUploadMbps: Double?
    let sampleCount: Int
    let successCount: Int
    let timestamp: Date

    var displayRepresentation: DisplayRepresentation {
        let dl = format(averageDownloadMbps)
        let ul = format(averageUploadMbps)
        let lat = format(averageLatencyMs)
        return DisplayRepresentation(
            title: "\(nodeIdentifier): ↓\(dl) ↑\(ul) ⏱\(lat)ms"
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
