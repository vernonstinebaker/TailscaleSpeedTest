import Foundation
import UniformTypeIdentifiers

public enum BenchmarkExportFormat: String, CaseIterable, Sendable {
    case csv = "CSV"
    case json = "JSON"
}

public struct BenchmarkExporter: Sendable {
    public init() {}

    public func exportBatch(_ batch: BenchmarkBatch, format: BenchmarkExportFormat) -> Data {
        switch format {
        case .csv:
            return csvForBatch(batch)
        case .json:
            return jsonForBatch(batch)
        }
    }

    public func exportSummary(aggregate: BenchmarkBatchAggregate, format: BenchmarkExportFormat) -> Data {
        switch format {
        case .csv:
            return csvForSummary(aggregate)
        case .json:
            return jsonForSummary(aggregate)
        }
    }

    private func csvForBatch(_ batch: BenchmarkBatch) -> Data {
        var lines = ["Node,Download Mbps,Upload Mbps,Ping ms,Test Server,Date"]
        for run in batch.runs {
            let agg = run.aggregate
            let name = batch.displayName(for: run.exitNodeID)
            let dl = agg.averageDownloadMbps.map { String(format: "%.2f", $0) } ?? ""
            let ul = agg.averageUploadMbps.map { String(format: "%.2f", $0) } ?? ""
            let ping = agg.averageLatencyMs.map { String(format: "%.2f", $0) } ?? ""
            lines.append("\(name),\(dl),\(ul),\(ping),\(batch.testServer),\(batch.createdAt)")
        }
        return lines.joined(separator: "\n").data(using: .utf8) ?? Data()
    }

    private func jsonForBatch(_ batch: BenchmarkBatch) -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        return (try? encoder.encode(batch)) ?? Data()
    }

    private func csvForSummary(_ aggregate: BenchmarkBatchAggregate) -> Data {
        var lines = ["Node,Avg Download Mbps,Download Range,Download CV %,Avg Upload Mbps,Avg Ping ms,Ping CV %"]
        for stats in aggregate.nodeStats {
            let name = stats.nodeID.rawValue
            let range = "\(Int(stats.minDownloadMbps))–\(Int(stats.maxDownloadMbps))"
            lines.append("\(name),\(String(format: "%.1f", stats.averageDownloadMbps)),\(range),\(String(format: "%.0f", stats.downloadCV)),\(String(format: "%.1f", stats.averageUploadMbps)),\(String(format: "%.0f", stats.averageLatencyMs)),\(String(format: "%.0f", stats.latencyCV))")
        }
        return lines.joined(separator: "\n").data(using: .utf8) ?? Data()
    }

    private func jsonForSummary(_ aggregate: BenchmarkBatchAggregate) -> Data {
        let dict: [String: Any] = [
            "totalRuns": aggregate.totalRuns,
            "testServer": aggregate.testServer,
            "createdAt": aggregate.createdAt.ISO8601Format(),
            "nodes": aggregate.nodeStats.map { stats in
                [
                    "nodeID": stats.nodeID.rawValue,
                    "averageDownloadMbps": stats.averageDownloadMbps,
                    "minDownloadMbps": stats.minDownloadMbps,
                    "maxDownloadMbps": stats.maxDownloadMbps,
                    "downloadCV": stats.downloadCV,
                    "averageUploadMbps": stats.averageUploadMbps,
                    "averageLatencyMs": stats.averageLatencyMs,
                    "latencyCV": stats.latencyCV
                ]
            }
        ]
        return (try? JSONSerialization.data(withJSONObject: dict, options: [.prettyPrinted, .sortedKeys])) ?? Data()
    }
}
