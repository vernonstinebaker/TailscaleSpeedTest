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
                row("Verification", verificationText)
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
                    Chart(throughputBars) { bar in
                        BarMark(
                            x: .value("Sample", bar.sampleLabel),
                            y: .value("Mbps", bar.mbps)
                        )
                        .foregroundStyle(by: .value("Metric", bar.metric))
                        .position(by: .value("Metric", bar.metric))
                        .cornerRadius(6)
                    }
                    .chartForegroundStyleScale([
                        "Download": AppTheme.download,
                        "Upload": AppTheme.upload
                    ])
                    .chartYAxisLabel("Mbps")
                    .chartLegend(position: .bottom, spacing: 12)
                    .frame(height: 220)
                    .padding(.vertical, 4)
                    .accessibilityLabel("Throughput chart")
                    .accessibilityValue(throughputSummary)
                }

                Section("Latency by Sample") {
                    Chart(chartSamples) { sample in
                        AreaMark(
                            x: .value("Sample", sample.label),
                            yStart: .value("Baseline", latencyDomain.lowerBound),
                            yEnd: .value("ms", sample.latency)
                        )
                        .foregroundStyle(
                            LinearGradient(
                                colors: [AppTheme.latency.opacity(0.26), AppTheme.latency.opacity(0.02)],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                        .interpolationMethod(.monotone)
                        LineMark(
                            x: .value("Sample", sample.label),
                            y: .value("ms", sample.latency)
                        )
                        .foregroundStyle(AppTheme.latency)
                        .lineStyle(StrokeStyle(lineWidth: 2.5))
                        .interpolationMethod(.monotone)
                        PointMark(
                            x: .value("Sample", sample.label),
                            y: .value("ms", sample.latency)
                        )
                        .foregroundStyle(AppTheme.latency)
                        .symbolSize(48)
                    }
                    .chartYScale(domain: latencyDomain)
                    .chartYAxisLabel("ms")
                    .frame(height: 200)
                    .padding(.vertical, 4)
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
        .toolbar(.hidden, for: .tabBar)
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

    private var throughputBars: [ThroughputBar] {
        chartSamples.flatMap { sample in
            [
                ThroughputBar(sampleLabel: sample.label, metric: "Download", mbps: sample.download),
                ThroughputBar(sampleLabel: sample.label, metric: "Upload", mbps: sample.upload)
            ]
        }
    }

    private var latencyDomain: ClosedRange<Double> {
        let values = chartSamples.map(\.latency)
        let minVal = max((values.min() ?? 0) - 5, 0)
        let maxVal = max((values.max() ?? 10) + 5, minVal + 10)
        return minVal ... maxVal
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

    var label: String {
        "S\(index)"
    }

    let index: Int
    let download: Double
    let upload: Double
    let latency: Double
}

private struct ThroughputBar: Identifiable {
    var id: String {
        "\(sampleLabel)-\(metric)"
    }

    let sampleLabel: String
    let metric: String
    let mbps: Double
}
