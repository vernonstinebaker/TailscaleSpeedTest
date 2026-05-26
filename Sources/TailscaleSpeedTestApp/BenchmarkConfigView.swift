import SwiftUI
import TailscaleSpeedTestCore

struct BenchmarkConfigView: View {
    @State private var model: BenchmarkConfigModel
    @State private var availableNodes: [ExitNode] = []
    @State private var showingShareSheet = false
    @State private var shareItems: [Any] = []
    @State private var showingOptions = false

    private let listModel: ExitNodeListModel
    private let runner: BenchmarkRunner
    private let store: ResultsStore

    init(model: BenchmarkConfigModel, listModel: ExitNodeListModel, runner: BenchmarkRunner, store: ResultsStore) {
        _model = State(initialValue: model)
        self.listModel = listModel
        self.runner = runner
        self.store = store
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

                Section {
                    Button("Benchmark All Exit Nodes") {
                        showingOptions = true
                    }
                    .disabled(availableNodes.isEmpty)
                    .frame(maxWidth: .infinity)
                }

                if let batch = model.currentBatch {
                    Section("Previous Results") {
                        SortableBatchComparisonTable(batch: batch)
                    }
                }

                if let error = model.error {
                    Section("Error") {
                        Text(error)
                            .foregroundStyle(.red)
                    }
                }
            }
            .navigationTitle("Benchmark")
            .toolbar {
                if let batch = model.currentBatch {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button {
                            shareBatch(batch)
                        } label: {
                            Image(systemName: "square.and.arrow.up")
                        }
                    }
                }
            }
            .task {
                await listModel.loadNodes()
                availableNodes = listModel.nodes
            }
            .sheet(isPresented: $showingOptions) {
                BatchBenchmarkOptionsSheet(
                    nodes: availableNodes,
                    runner: runner,
                    store: store,
                    sampleCount: model.sampleCount,
                    timeout: model.timeout
                )
            }
            .overlay {
                if showingShareSheet {
                    ShareSheet(items: shareItems, isPresented: $showingShareSheet)
                }
            }
        }
    }

    private func shareBatch(_ batch: BenchmarkBatch) {
        guard let url = BenchmarkExporter().writeBatchCSV(batch) else { return }
        shareItems = [url]
        showingShareSheet = true
    }
}

private struct BatchBenchmarkOptionsSheet: View {
    let nodes: [ExitNode]
    let runner: BenchmarkRunner
    let store: ResultsStore
    let sampleCount: Int
    let timeout: TimeInterval
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section("How do you want to switch exit nodes?") {
                    NavigationLink {
                        GuidedBatchBenchmarkView(
                            nodes: nodes,
                            runner: runner,
                            store: store,
                            sampleCount: sampleCount,
                            timeout: timeout
                        )
                    } label: {
                        Label("Switch Manually", systemImage: "hand.tap")
                    }

                    Button {
                        openShortcuts()
                    } label: {
                        Label("Use Shortcuts", systemImage: "wand.and.stars")
                    }
                }

                Section {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("About Shortcuts")
                            .font(.headline)
                        Text(
                            "Tailscale provides a Shortcuts action that can switch your active exit node. " +
                                "Create a Shortcut that loops through your exit nodes, switches each one, then runs this app's benchmark action."
                        )
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Text("The manual option lets you switch exit nodes yourself in the Tailscale app, one at a time.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 4)
                }
            }
            .navigationTitle("Benchmark Options")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
    }

    private func openShortcuts() {
        guard let url = URL(string: "shortcuts://") else { return }
        UIApplication.shared.open(url)
    }
}
