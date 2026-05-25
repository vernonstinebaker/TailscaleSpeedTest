import Foundation

public enum BenchmarkRunCSVExporter {
    private static let header = "Run ID,Exit Node ID,Strategy,Created At,Avg Latency (ms),Avg Download (Mbps),Avg Upload (Mbps),Samples,Verification State\n"

    private static func isoString(from date: Date) -> String {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return formatter.string(from: date)
    }

    public static func export(runs: [BenchmarkRun]) -> String {
        var csv = header
        for run in runs {
            let agg = run.aggregate
            let avgLatency = agg.averageLatencyMs.map { String(format: "%.2f", $0) } ?? ""
            let avgDownload = agg.averageDownloadMbps.map { String(format: "%.2f", $0) } ?? ""
            let avgUpload = agg.averageUploadMbps.map { String(format: "%.2f", $0) } ?? ""
            let strategy: String = {
                switch run.configuration.targetStrategy {
                case let .fixed(id): return "fixed:\(id)"
                case .dynamic: return "dynamic"
                }
            }()
            csv += [
                run.id.uuidString,
                run.exitNodeID.rawValue,
                strategy,
                isoString(from: run.createdAt),
                avgLatency,
                avgDownload,
                avgUpload,
                "\(run.samples.count)",
                verificationLabel(run.verificationState),
            ].joined(separator: ",")
            csv += "\n"
        }
        return csv
    }

    private static func verificationLabel(_ state: BenchmarkRun.VerificationState) -> String {
        switch state {
        case .verified: return "verified"
        case .unknown: return "unknown"
        case let .unverified(reason): return "unverified: \(reason)"
        }
    }
}
