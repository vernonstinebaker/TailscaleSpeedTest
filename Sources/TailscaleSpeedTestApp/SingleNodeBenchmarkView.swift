import SwiftUI
import TailscaleSpeedTestCore

struct SingleNodeBenchmarkView: View {
    let node: ExitNode
    @State private var model: BenchmarkConfigModel
    @State private var showingShareSheet = false
    @State private var shareItems: [Any] = []
    @State private var activeTask: Task<Void, Never>?

    init(
        node: ExitNode,
        runner: BenchmarkRunner,
        store: ResultsStore,
        serverURLProvider: @escaping @MainActor () -> String = { UserDefaults.benchmarkServerURL }
    ) {
        self.node = node
        _model = State(initialValue: BenchmarkConfigModel(
            runner: runner,
            store: store,
            serverURLProvider: serverURLProvider
        ))
    }

    var body: some View {
        Form {
            Section("Node") {
                LabeledContent("Name", value: node.displayName)
                LabeledContent("ID") {
                    Text(node.id.rawValue)
                        .font(.footnote.monospaced())
                        .foregroundStyle(.secondary)
                        .textSelection(.enabled)
                }
                if let ip = node.tailscaleIP {
                    LabeledContent("Tailscale IP") {
                        Text(ip)
                            .font(.footnote.monospaced())
                            .foregroundStyle(.secondary)
                            .textSelection(.enabled)
                    }
                }
                LabeledContent("Target") {
                    Text(UserDefaults.benchmarkHost(from: model.currentServerURL))
                        .font(.footnote.monospaced())
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                }
            }

            Section("Configuration") {
                Stepper(value: $model.sampleCount, in: 1 ... 10) {
                    LabeledContent("Samples") {
                        Text("\(model.sampleCount)")
                            .monospacedDigit()
                    }
                }
                Stepper(value: $model.timeout, in: 5 ... 120, step: 5) {
                    LabeledContent("Timeout") {
                        Text("\(Int(model.timeout))s")
                            .monospacedDigit()
                    }
                }
            }

            if let batch = model.currentBatch, let run = batch.runs.first {
                Section("Results") {
                    let agg = run.aggregate
                    metricRow("Download", value: formatMbps(agg.averageDownloadMbps), color: AppTheme.download)
                    metricRow("Upload", value: formatMbps(agg.averageUploadMbps), color: AppTheme.upload)
                    metricRow("Ping", value: formatMs(agg.averageLatencyMs), color: AppTheme.latency)
                    LabeledContent("Successful") {
                        Text("\(agg.successCount)/\(agg.sampleCount)")
                            .monospacedDigit()
                            .foregroundStyle(.secondary)
                    }
                }
            }

            if let error = model.error {
                Section("Error") {
                    Text(error)
                        .foregroundStyle(AppTheme.failure)
                }
            }

            Section {
                Button {
                    activeTask = Task {
                        await model.runSingle(node: node)
                        activeTask = nil
                    }
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "speedometer")
                        Text("Benchmark \(node.displayName)")
                            .fontWeight(.semibold)
                    }
                    .foregroundStyle(model.isRunning ? Color.secondary : AppTheme.onAccent)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
                }
                .buttonStyle(.borderedProminent)
                .disabled(model.isRunning)
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets(top: 4, leading: 0, bottom: 4, trailing: 0))
            }
        }
        .navigationTitle(node.displayName)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if let batch = model.currentBatch {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        shareBatch(batch)
                    } label: {
                        Image(systemName: "square.and.arrow.up")
                    }
                    .accessibilityLabel("Share Benchmark CSV")
                }
            }
        }
        .overlay {
            if model.isRunning {
                VStack(spacing: 16) {
                    ProgressView()
                        .scaleEffect(1.2)
                    Text("Benchmarking \(node.displayName)...")
                        .font(.headline)
                    Button("Cancel", role: .destructive) {
                        activeTask?.cancel()
                    }
                    .buttonStyle(.bordered)
                }
                .padding(28)
                .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
            }
        }
        .overlay {
            if showingShareSheet {
                ShareSheet(items: shareItems, isPresented: $showingShareSheet)
            }
        }
        .onDisappear {
            activeTask?.cancel()
        }
    }

    private func metricRow(_ label: String, value: String, color: Color) -> some View {
        LabeledContent(label) {
            Text(value)
                .font(.body.monospacedDigit().weight(.medium))
                .foregroundStyle(color)
        }
    }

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
