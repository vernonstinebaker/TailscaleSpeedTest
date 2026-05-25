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
                Section("Exit Node") {
                    Picker("Node", selection: $model.selectedNodeID) {
                        Text("Select a node").tag(nil as ExitNodeIdentifier?)
                        ForEach(availableNodes) { node in
                            Text(node.displayName).tag(node.id as ExitNodeIdentifier?)
                        }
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

                if model.isRunning {
                    Section {
                        HStack {
                            ProgressView()
                            Text("Running benchmark...")
                        }
                    }
                }

                if let result = model.result {
                    Section("Result") {
                        BenchmarkResultView(run: result)
                    }
                }

                if let error = model.error {
                    Section("Error") {
                        Text(error)
                            .foregroundStyle(.red)
                    }
                }

                Section {
                    Button("Run Benchmark") {
                        Task { await model.runBenchmark() }
                    }
                    .disabled(model.selectedNodeID == nil || model.isRunning)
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

private struct BenchmarkResultView: View {
    let run: BenchmarkRun

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            metricRow("Latency", value: run.aggregate.averageLatencyMs, unit: "ms")
            metricRow("Download", value: run.aggregate.averageDownloadMbps, unit: "Mbps")
            metricRow("Upload", value: run.aggregate.averageUploadMbps, unit: "Mbps")
            HStack {
                Text("Samples")
                Spacer()
                Text("\(run.aggregate.successCount)/\(run.aggregate.sampleCount)")
                    .foregroundStyle(.secondary)
            }
        }
    }

    private func metricRow(_ label: String, value: Double?, unit: String) -> some View {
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
