import SwiftUI
import TailscaleSpeedTestCore

struct GuidedBatchBenchmarkView: View {
    @State private var model: GuidedBatchBenchmarkModel
    @State private var showingShareSheet = false
    @State private var shareItems: [Any] = []

    init(nodes: [ExitNode], runner: BenchmarkRunner, store: ResultsStore, sampleCount: Int, timeout: TimeInterval) {
        let configuration = BenchmarkConfiguration(
            targetStrategy: .fixed(identifier: "https://benchmark.example.com"),
            sampleCount: max(sampleCount, 1),
            timeoutInterval: max(timeout, 1)
        )
        _model = State(initialValue: GuidedBatchBenchmarkModel(
            nodes: nodes,
            runner: runner,
            store: store,
            configuration: configuration
        ))
    }

    var body: some View {
        NavigationStack {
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
            }
            .navigationTitle("Guided Benchmark")
            .toolbar {
                if case let .allComplete(batch) = model.step {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button {
                            shareBatch(batch)
                        } label: {
                            Image(systemName: "square.and.arrow.up")
                        }
                    }
                }
            }
            .overlay {
                if showingShareSheet {
                    ShareSheet(items: shareItems, isPresented: $showingShareSheet)
                }
            }
        }
        .onAppear {
            model.start()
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
            VStack(alignment: .leading, spacing: 12) {
                Text(node.displayName)
                    .font(.headline)
                if let ip = node.tailscaleIP {
                    Text(ip)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Divider()
                Label(
                    "Open the Tailscale app and switch to this exit node.",
                    systemImage: "arrow.up.forward.app"
                )
                .font(.subheadline)
                .foregroundStyle(.secondary)
            }
            .padding(.vertical, 4)

            Button("Benchmark This Node") {
                Task { await model.measureCurrentNode() }
            }
            .disabled(model.isMeasuring)
            .frame(maxWidth: .infinity)

            Button("Skip This Node") {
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
            .padding(32)
            .frame(maxWidth: .infinity)
        }
    }

    private func nodeCompleteSection(node: ExitNode, run: BenchmarkRun) -> some View {
        Section("Results for \(node.displayName)") {
            let agg = run.aggregate
            LabeledContent("Download", value: formatMbps(agg.averageDownloadMbps))
            LabeledContent("Upload", value: formatMbps(agg.averageUploadMbps))
            LabeledContent("Ping", value: formatMs(agg.averageLatencyMs))

            Button("Next Node") {
                model.nextNode()
            }
            .frame(maxWidth: .infinity)
        }
    }

    private func allCompleteSection(batch: BenchmarkBatch) -> some View {
        Section("All Results") {
            SortableBatchComparisonTable(batch: batch)
        }
    }

    private func errorSection(node: ExitNode, message: String) -> some View {
        Section {
            VStack(alignment: .leading, spacing: 12) {
                Text("Failed to benchmark \(node.displayName)")
                    .font(.headline)
                Text(message)
                    .foregroundStyle(.red)
            }
            .padding(.vertical, 4)

            Button("Retry This Node") {
                Task { await model.measureCurrentNode() }
            }
            .frame(maxWidth: .infinity)

            Button("Skip This Node") {
                model.skipNode()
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
