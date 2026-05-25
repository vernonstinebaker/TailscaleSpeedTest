import SwiftUI
import TailscaleSpeedTestCore

struct RunDetailView: View {
    let run: BenchmarkRun

    var body: some View {
        List {
            Section("Node") {
                row("Identifier", run.exitNodeID.rawValue)
                row("Target", run.configuration.targetStrategyLabel)
            }

            Section("Configuration") {
                row("Samples", "\(run.configuration.sampleCount)")
                row("Timeout", "\(Int(run.configuration.timeoutInterval))s")
            }

            Section("Aggregate") {
                metric("Average Latency", value: run.aggregate.averageLatencyMs, unit: "ms")
                metric("Median Latency", value: run.aggregate.medianLatencyMs, unit: "ms")
                metric("Average Download", value: run.aggregate.averageDownloadMbps, unit: "Mbps")
                metric("Median Download", value: run.aggregate.medianDownloadMbps, unit: "Mbps")
                metric("Average Upload", value: run.aggregate.averageUploadMbps, unit: "Mbps")
                metric("Median Upload", value: run.aggregate.medianUploadMbps, unit: "Mbps")
                row("Successful", "\(run.aggregate.successCount)/\(run.aggregate.sampleCount)")
                row("Duration", String(format: "%.1fs", run.aggregate.duration))
            }

            Section("Samples") {
                ForEach(Array(run.samples.enumerated()), id: \.element.id) { index, sample in
                    VStack(alignment: .leading) {
                        Text("Sample \(index + 1)")
                            .font(.subheadline)
                        if case let .failure(reason) = sample.outcome {
                            Text("Failed: \(reason)")
                                .font(.caption)
                                .foregroundStyle(.red)
                        } else {
                            HStack {
                                if let latencyValue = sample.latencyMilliseconds {
                                    Text(String(format: "%.1fms", latencyValue))
                                }
                                if let downloadValue = sample.downloadMbps {
                                    Text(String(format: "↓%.1f", downloadValue))
                                }
                                if let uploadValue = sample.uploadMbps {
                                    Text(String(format: "↑%.1f", uploadValue))
                                }
                            }
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        }
                    }
                    .padding(.vertical, 2)
                }
            }

            Section("Timing") {
                row("Created", run.createdAt.formatted(date: .abbreviated, time: .shortened))
            }
        }
        .navigationTitle("Run Detail")
    }

    private func row(_ label: String, _ value: String) -> some View {
        HStack {
            Text(label)
            Spacer()
            Text(value)
                .foregroundStyle(.secondary)
        }
    }

    private func metric(_ label: String, value: Double?, unit: String) -> some View {
        HStack {
            Text(label)
            Spacer()
            if let value {
                Text(String(format: "%.1f", value))
                    .font(.system(.body, design: .monospaced))
                Text(unit)
                    .foregroundStyle(.secondary)
                    .font(.caption)
            } else {
                Text("—")
                    .foregroundStyle(.secondary)
            }
        }
    }
}

private extension BenchmarkConfiguration.TargetStrategy {
    var label: String {
        switch self {
        case let .fixed(id): return id
        case .dynamic: return "Dynamic"
        }
    }
}

private extension BenchmarkConfiguration {
    var targetStrategyLabel: String {
        targetStrategy.label
    }
}
