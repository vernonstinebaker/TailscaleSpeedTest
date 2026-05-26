import SwiftUI
import TailscaleSpeedTestCore

struct BenchmarkConfigView: View {
    @State private var model: BenchmarkConfigModel
    @State private var availableNodes: [ExitNode] = []

    private let listModel: ExitNodeListModel

    init(model: BenchmarkConfigModel, listModel: ExitNodeListModel) {
        _model = State(initialValue: model)
        self.listModel = listModel
    }

    var body: some View {
        NavigationStack {
            Form {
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

                if model.isRunning {
                    Section {
                        HStack {
                            ProgressView()
                            Text("Running benchmarks for all exit nodes...")
                        }
                    }
                }

                if let batch = model.currentBatch {
                    Section("Results") {
                        BatchComparisonTable(batch: batch)
                    }
                }

                if let error = model.error {
                    Section("Error") {
                        Text(error)
                            .foregroundStyle(.red)
                    }
                }

                Section {
                    Button("Run All Exit Nodes") {
                        Task { await model.runBatch(nodes: availableNodes) }
                    }
                    .disabled(model.isRunning || availableNodes.isEmpty)
                    .frame(maxWidth: .infinity)
                }
            }
            .navigationTitle("Benchmark")
            .task {
                await listModel.loadNodes()
                availableNodes = listModel.nodes
            }
        }
    }
}

struct BatchComparisonTable: View {
    let batch: BenchmarkBatch

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(batch.createdAt, style: .date)
                .font(.caption)
                .foregroundStyle(.secondary)

            Text("Test Server: \(batch.testServer)")
                .font(.caption)
                .foregroundStyle(.secondary)

            Grid(alignment: .leading, horizontalSpacing: 16, verticalSpacing: 8) {
                GridRow {
                    Text("Node").font(.caption).bold()
                    Text("↓ Mbps").font(.caption).bold()
                    Text("↑ Mbps").font(.caption).bold()
                    Text("Ping").font(.caption).bold()
                }
                .foregroundStyle(.secondary)

                Divider()

                ForEach(batch.runs, id: \.exitNodeID) { run in
                    let agg = run.aggregate
                    GridRow {
                        Text(run.exitNodeID.rawValue)
                            .font(.system(.body, design: .monospaced))
                        Text(formatMbps(agg.averageDownloadMbps))
                        Text(formatMbps(agg.averageUploadMbps))
                        Text(formatMs(agg.averageLatencyMs))
                    }
                }
            }
        }
    }

    private func formatMbps(_ value: Double?) -> String {
        guard let value else { return "—" }
        return String(format: "%.2f", value)
    }

    private func formatMs(_ value: Double?) -> String {
        guard let value else { return "—" }
        return String(format: "%.2f", value)
    }
}
