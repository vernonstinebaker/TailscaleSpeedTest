import SwiftUI
import TailscaleSpeedTestCore
import UIKit

struct GuidedBatchBenchmarkView: View {
    @State private var model: GuidedBatchBenchmarkModel
    @State private var showingShareSheet = false
    @State private var shareItems: [Any] = []
    @State private var copiedTarget: String?

    init(
        nodes: [ExitNode],
        runner: BenchmarkRunner,
        store: ResultsStore,
        configuration: BenchmarkConfiguration
    ) {
        _model = State(initialValue: GuidedBatchBenchmarkModel(
            nodes: nodes,
            runner: runner,
            store: store,
            configuration: configuration
        ))
    }

    var body: some View {
        Form {
            switch model.step {
            case .idle:
                idleSection
            case let .prompt(node, index, total):
                promptSection(node: node, index: index, total: total)
            case let .measuring(node):
                measuringSection(node: node)
            case let .nodeComplete(node, run):
                nodeCompleteSection(node: node, run: run)
            case let .allComplete(batch):
                allCompleteSection(batch: batch)
            case let .error(node, message):
                errorSection(node: node, message: message)
            }

            if let saveError = model.saveError {
                Section("Save Warning") {
                    Text(saveError)
                        .foregroundStyle(AppTheme.failure)
                        .font(.footnote)
                }
            }
        }
        .navigationTitle("Guided Benchmark")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if case let .allComplete(batch) = model.step {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        shareBatch(batch)
                    } label: {
                        Image(systemName: "square.and.arrow.up")
                    }
                    .accessibilityLabel("Share Batch CSV")
                }
            }
        }
        .overlay {
            if showingShareSheet {
                ShareSheet(items: shareItems, isPresented: $showingShareSheet)
            }
        }
        .onAppear {
            if case .idle = model.step {
                model.start()
            }
        }
    }

    // MARK: - Sections

    private var idleSection: some View {
        Section {
            ProgressView("Preparing...")
        }
    }

    private func promptSection(node: ExitNode, index: Int, total: Int) -> some View {
        Section("Step \(index) of \(total)") {
            ProgressView(value: Double(max(index - 1, 0)), total: Double(max(total, 1)))
                .tint(AppTheme.accent)

            VStack(alignment: .leading, spacing: 10) {
                Text(node.displayName)
                    .font(.headline)
                if let ip = node.tailscaleIP {
                    Text(ip)
                        .font(.caption.monospaced())
                        .foregroundStyle(.secondary)
                }
                Label(
                    "Switch to this exit node in the Tailscale app, wait 5–10 seconds, then benchmark.",
                    systemImage: "arrow.up.forward.app"
                )
                .font(.subheadline)
                .foregroundStyle(.secondary)
            }
            .padding(.vertical, 4)

            Button {
                UIPasteboard.general.string = node.displayName
                copiedTarget = node.displayName
            } label: {
                Label(
                    copiedTarget == node.displayName ? "Copied \(node.displayName)" : "Copy Node Name",
                    systemImage: copiedTarget == node.displayName ? "checkmark" : "doc.on.doc"
                )
            }

            Button {
                copiedTarget = nil
                Task { await model.measureCurrentNode() }
            } label: {
                Text("Benchmark This Node")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .disabled(model.isMeasuring)

            Button("Skip This Node") {
                copiedTarget = nil
                model.skipNode()
            }
            .frame(maxWidth: .infinity)
            .foregroundStyle(.secondary)
        }
    }

    private func measuringSection(node: ExitNode) -> some View {
        Section("Measuring \(node.displayName)") {
            VStack(spacing: 16) {
                ProgressView()
                    .scaleEffect(1.2)
                Text("Running benchmark...")
                    .font(.headline)
            }
            .padding(28)
            .frame(maxWidth: .infinity)
        }
    }

    private func nodeCompleteSection(node: ExitNode, run: BenchmarkRun) -> some View {
        Section("Results for \(node.displayName)") {
            let agg = run.aggregate
            LabeledContent("Download") {
                Text(formatMbps(agg.averageDownloadMbps))
                    .monospacedDigit()
                    .foregroundStyle(AppTheme.download)
            }
            LabeledContent("Upload") {
                Text(formatMbps(agg.averageUploadMbps))
                    .monospacedDigit()
                    .foregroundStyle(AppTheme.upload)
            }
            LabeledContent("Ping") {
                Text(formatMs(agg.averageLatencyMs))
                    .monospacedDigit()
                    .foregroundStyle(AppTheme.latency)
            }

            Button("Next Node") {
                model.nextNode()
            }
            .frame(maxWidth: .infinity)
        }
    }

    private func allCompleteSection(batch: BenchmarkBatch) -> some View {
        Section("All Results") {
            if batch.runs.isEmpty {
                ContentUnavailableView(
                    "No Nodes Benchmarked",
                    systemImage: "speedometer",
                    description: Text("All nodes were skipped.")
                )
            } else {
                SortableBatchComparisonTable(batch: batch)
            }
        }
    }

    private func errorSection(node: ExitNode, message: String) -> some View {
        Section {
            VStack(alignment: .leading, spacing: 10) {
                Text("Failed to benchmark \(node.displayName)")
                    .font(.headline)
                Text(message)
                    .foregroundStyle(AppTheme.failure)
            }
            .padding(.vertical, 4)

            Button("Retry This Node") {
                Task { await model.retryCurrentNode() }
            }
            .frame(maxWidth: .infinity)

            Button("Skip This Node") {
                model.skipAfterError()
            }
            .frame(maxWidth: .infinity)
            .foregroundStyle(.secondary)
        }
    }

    // MARK: - Helpers

    private func shareBatch(_ batch: BenchmarkBatch) {
        guard let url = BenchmarkExporter().writeBatchCSV(batch) else { return }
        shareItems = [url]
        showingShareSheet = true
    }

    private func formatMbps(_ value: Double?) -> String {
        guard let value else { return "—" }
        return String(format: "%.2f Mbps", value)
    }

    private func formatMs(_ value: Double?) -> String {
        guard let value else { return "—" }
        return String(format: "%.2f ms", value)
    }
}
