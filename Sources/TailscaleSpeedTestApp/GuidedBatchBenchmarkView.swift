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
        Section {
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("Step \(index) of \(total)")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                    Spacer()
                    Text("\(max(index - 1, 0))/\(total) done")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.tertiary)
                }
                ProgressView(value: Double(max(index - 1, 0)), total: Double(max(total, 1)))
                    .tint(AppTheme.accent)
            }
            .padding(.vertical, 2)

            VStack(alignment: .leading, spacing: 8) {
                Text(node.displayName)
                    .font(.title3.weight(.semibold))
                if let ip = node.tailscaleIP {
                    Text(ip)
                        .font(.footnote.monospaced())
                        .foregroundStyle(.secondary)
                }
                HStack(alignment: .top, spacing: 6) {
                    Image(systemName: "arrow.up.forward.app")
                        .foregroundStyle(AppTheme.accent)
                    Text("Switch to this exit node in the Tailscale app, wait 5–10 seconds, then benchmark.")
                        .foregroundStyle(.secondary)
                }
                .font(.subheadline)
            }
            .padding(.vertical, 4)

            copyButtonsRow(for: node)

            Button {
                copiedTarget = nil
                Task { await model.measureCurrentNode() }
            } label: {
                Text("Benchmark This Node")
                    .fontWeight(.semibold)
                    .foregroundStyle(model.isMeasuring ? Color.secondary : AppTheme.onAccent)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 4)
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

    private func copyButtonsRow(for node: ExitNode) -> some View {
        HStack(spacing: 12) {
            Button {
                UIPasteboard.general.string = node.displayName
                copiedTarget = "name"
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: copiedTarget == "name" ? "checkmark" : "doc.on.doc")
                    Text(copiedTarget == "name" ? "Copied Name" : "Copy Name")
                }
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)

            if let ip = node.tailscaleIP {
                Button {
                    UIPasteboard.general.string = ip
                    copiedTarget = "ip"
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: copiedTarget == "ip" ? "checkmark" : "doc.on.doc")
                        Text(copiedTarget == "ip" ? "Copied IP" : "Copy IP")
                    }
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
            }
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
