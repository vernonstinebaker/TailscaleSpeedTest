import SwiftUI
import TailscaleSpeedTestCore

struct SingleNodeBenchmarkView: View {
    let node: ExitNode
    @State private var model: BenchmarkConfigModel
    @State private var showingShareSheet = false
    @State private var shareItems: [Any] = []

    init(node: ExitNode, runner: BenchmarkRunner, store: ResultsStore) {
        self.node = node
        _model = State(initialValue: BenchmarkConfigModel(runner: runner, store: store))
    }

    var body: some View {
        Form {
            Section("Node") {
                LabeledContent("Name", value: node.displayName)
                LabeledContent("ID", value: node.id.rawValue)
                if let ip = node.tailscaleIP {
                    LabeledContent("Tailscale IP", value: ip)
                }
            }

            Section("Configuration") {
                Stepper("Samples: \(model.sampleCount)", value: $model.sampleCount, in: 1 ... 10)
                HStack {
                    Text("Timeout")
                    Spacer()
                    Text("\(Int(model.timeout))s")
                    Stepper("Timeout", value: $model.timeout, in: 5 ... 120)
                        .labelsHidden()
                }
            }

            if let batch = model.currentBatch {
                Section("Results") {
                    if let run = batch.runs.first {
                        let agg = run.aggregate
                        LabeledContent("Download", value: formatMbps(agg.averageDownloadMbps))
                        LabeledContent("Upload", value: formatMbps(agg.averageUploadMbps))
                        LabeledContent("Ping", value: formatMs(agg.averageLatencyMs))
                    }
                }
            }

            if let error = model.error {
                Section("Error") {
                    Text(error)
                        .foregroundStyle(.red)
                }
            }

            Section {
                Button("Benchmark \(node.displayName)") {
                    Task { await model.runSingle(node: node) }
                }
                .disabled(model.isRunning)
                .frame(maxWidth: .infinity)
            }
        }
        .navigationTitle("Benchmark")
        .toolbar {
            if model.currentBatch != nil {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        if let batch = model.currentBatch {
                            shareBatch(batch)
                        }
                    } label: {
                        Image(systemName: "square.and.arrow.up")
                    }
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
                }
                .padding(32)
                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16))
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .overlay {
            if showingShareSheet {
                ShareSheet(items: shareItems, isPresented: $showingShareSheet)
            }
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
