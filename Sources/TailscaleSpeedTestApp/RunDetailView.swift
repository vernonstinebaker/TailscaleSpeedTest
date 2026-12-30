import Charts
import SwiftUI
import TailscaleSpeedTestCore

struct RunDetailView: View {
    let run: BenchmarkRun

    var body: some View {
        List {
            Section("Node") {
                row("Identifier", run.exitNodeID.rawValue, monospaced: true)
                row("Target", run.configuration.targetStrategyLabel, monospaced: true)
                row("Verification", verificationText, monospaced: false)
            }

            Section("Configuration") {
                row("Samples", "\(run.configuration.sampleCount)", monospacedDigit: true)
                row("Timeout", "\(Int(run.configuration.timeoutInterval))s", monospacedDigit: true)
            }

            Section("Aggregate") {
                metric("Average Latency", value: run.aggregate.averageLatencyMs, unit: "ms", color: AppTheme.latency)
                metric("Median Latency", value: run.aggregate.medianLatencyMs, unit: "ms", color: AppTheme.latency)
                metric(
                    "Average Download",
                    value: run.aggregate.averageDownloadMbps,
                    unit: "Mbps",
                    color: AppTheme.download
                )
                metric(
                    "Median Download",
                    value: run.aggregate.medianDownloadMbps,
                    unit: "Mbps",
                    color: AppTheme.download
                )
                metric("Average Upload", value: run.aggregate.averageUploadMbps, unit: "Mbps", color: AppTheme.upload)
                metric("Median Upload", value: run.aggregate.medianUploadMbps, unit: "Mbps", color: AppTheme.upload)
                row("Successful", "\(run.aggregate.successCount)/\(run.aggregate.sampleCount)", monospacedDigit: true)
                row("Duration", String(format: "%.1fs", run.aggregate.duration), monospacedDigit: true)
            }

            Section("Samples") {
                ForEach(Array(run.samples.enumerated()), id: \.element.id) { index, sample in
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Sample \(index + 1)")
                            .font(.subheadline.weight(.medium))
                        if case let .failure(reason) = sample.outcome {
                            Text("Failed: \(reason)")
                                .font(.caption)
                                .foregroundStyle(AppTheme.failure)
                        } else {
                            HStack(spacing: 12) {
                                if let latencyValue = sample.latencyMilliseconds {
                                    Text(String(format: "%.1f ms", latencyValue))
                                        .foregroundStyle(AppTheme.latency)
                                }
                                if let downloadValue = sample.downloadMbps {
                                    Text(String(format: "↓ %.1f Mbps", downloadValue))
                                        .foregroundStyle(AppTheme.download)
                                }
                                if let uploadValue = sample.uploadMbps {
                                    Text(String(format: "↑ %.1f Mbps", uploadValue))
                                        .foregroundStyle(AppTheme.upload)
                                }
                            }
                            .font(.caption.monospacedDigit())
                        }
                    }
                    .padding(.vertical, 2)
                }
            }

            if !chartSamples.isEmpty {
                Section("Throughput by Sample") {
                    Chart(chartSamples) { sample in
                        BarMark(
                            x: .value("Sample", sample.index),
                            y: .value("Mbps", sample.download)
                        )
                        .foregroundStyle(AppTheme.download)
                        .position(by: .value("Metric", "Download"))
                        BarMark(
                            x: .value("Sample", sample.index),
                            y: .value("Mbps", sample.upload)
                        )
                        .foregroundStyle(AppTheme.upload)
                        .position(by: .value("Metric", "Upload"))
                    }
                    .frame(height: 200)
                    .chartXAxis {
                        AxisMarks(values: chartSamples.map(\.index))
                    }
                    .chartYAxisLabel("Mbps")
                    .chartLegend(position: .bottom)
                    .accessibilityLabel("Throughput chart")
                    .accessibilityValue(throughputSummary)
                }

                Section("Latency by Sample") {
                    Chart(chartSamples) { sample in
                        LineMark(
                            x: .value("Sample", sample.index),
                            y: .value("ms", sample.latency)
                        )
                        .foregroundStyle(AppTheme.latency)
                        PointMark(
                            x: .value("Sample", sample.index),
                            y: .value("ms", sample.latency)
                        )
                        .foregroundStyle(AppTheme.latency)
                    }
                    .frame(height: 200)
                    .chartXAxis {
                        AxisMarks(values: chartSamples.map(\.index))
                    }
                    .chartYAxisLabel("ms")
                    .accessibilityLabel("Latency chart")
                    .accessibilityValue(latencySummary)
                }
            }

            Section("Timing") {
                row("Created", run.createdAt.formatted(date: .abbreviated, time: .shortened), monospacedDigit: true)
            }
        }
        .navigationTitle("Run Detail")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var verificationText: String {
        switch run.verificationState {
        case .verified:
            "Verified"
        case let .unverified(reason):
            "Unverified (\(reason))"
        case .unknown:
            "Not verified"
        }
    }

    private var chartSamples: [ChartSample] {
        run.samples
            .enumerated()
            .compactMap { index, sample in
                let hasMetric = sample.downloadMbps != nil ||
                    sample.uploadMbps != nil ||
                    sample.latencyMilliseconds != nil
                guard sample.outcome == .success, hasMetric else { return nil }
                return ChartSample(
                    index: index + 1,
                    download: sample.downloadMbps ?? 0,
                    upload: sample.uploadMbps ?? 0,
                    latency: sample.latencyMilliseconds ?? 0
                )
            }
    }

    private var throughputSummary: String {
        let download = run.aggregate.averageDownloadMbps
            .map { String(format: "%.1f Mbps download", $0) } ?? "no download"
        let upload = run.aggregate.averageUploadMbps
            .map { String(format: "%.1f Mbps upload", $0) } ?? "no upload"
        return "\(chartSamples.count) samples, average \(download), \(upload)"
    }

    private var latencySummary: String {
        let lat = run.aggregate.averageLatencyMs.map { String(format: "%.1f ms", $0) } ?? "no latency"
        return "\(chartSamples.count) samples, average \(lat)"
    }

    private func row(
        _ label: String,
        _ value: String,
        monospaced: Bool = false,
        monospacedDigit: Bool = false
    ) -> some View {
        LabeledContent(label) {
            Text(value)
                .font(monospaced ? .footnote.monospaced() : (monospacedDigit ? .body.monospacedDigit() : .body))
                .foregroundStyle(.secondary)
                .textSelection(.enabled)
        }
    }

    private func metric(_ label: String, value: Double?, unit: String, color: Color) -> some View {
        HStack {
            Text(label)
            Spacer()
            if let value {
                Text(String(format: "%.1f", value))
                    .font(.body.monospacedDigit().weight(.medium))
                    .foregroundStyle(color)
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
        case let .fixed(id): id
        case .dynamic: "Dynamic"
        }
    }
}

private extension BenchmarkConfiguration {
    var targetStrategyLabel: String {
        targetStrategy.label
    }
}

private struct ChartSample: Identifiable {
    var id: Int {
        index
    }

    let index: Int
    let download: Double
    let upload: Double
    let latency: Double
}
