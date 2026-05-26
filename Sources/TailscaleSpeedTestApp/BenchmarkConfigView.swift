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
                    .disabled(availableNodes.isEmpty || ShortcutBatchOrchestrator.shared.phase != .idle)
                    .frame(maxWidth: .infinity)
                }

                automatedBatchSection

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
                    configuration: BenchmarkConfiguration(
                        targetStrategy: .fixed(identifier: "https://benchmark.example.com"),
                        sampleCount: model.sampleCount,
                        timeoutInterval: model.timeout
                    )
                )
            }
            .overlay {
                if showingShareSheet {
                    ShareSheet(items: shareItems, isPresented: $showingShareSheet)
                }
            }
        }
    }

    @ViewBuilder
    private var automatedBatchSection: some View {
        switch ShortcutBatchOrchestrator.shared.phase {
        case .idle:
            EmptyView()

        case let .waitingForSwitch(nodeName, current, total):
            Section("Automated Batch") {
                HStack {
                    Text("Switching to \(nodeName)")
                    Spacer()
                    Text("\(current)/\(total)")
                        .foregroundStyle(.secondary)
                }
                ProgressView(value: Double(current - 1), total: Double(total))
                Button("Cancel") {
                    ShortcutBatchOrchestrator.shared.cancel()
                }
                .foregroundStyle(.red)
            }

        case let .benchmarking(nodeName, current, total):
            Section("Automated Batch") {
                HStack {
                    Text("Benchmarking \(nodeName)")
                    Spacer()
                    Text("\(current)/\(total)")
                        .foregroundStyle(.secondary)
                }
                ProgressView(value: Double(current), total: Double(total))
                Button("Cancel") {
                    ShortcutBatchOrchestrator.shared.cancel()
                }
                .foregroundStyle(.red)
            }

        case let .complete(batch):
            Section("Automated Batch Complete") {
                Text("\(batch.runs.count) node(s) benchmarked")
                Button("Dismiss") {
                    ShortcutBatchOrchestrator.shared.phase = .idle
                }
            }

        case let .failed(message):
            Section("Automated Batch Failed") {
                Text(message)
                    .foregroundStyle(.red)
                Button("Dismiss") {
                    ShortcutBatchOrchestrator.shared.phase = .idle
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
    let configuration: BenchmarkConfiguration
    @Environment(\.dismiss) private var dismiss

    @State private var shortcutName = ShortcutBatchOrchestrator.shared.shortcutName

    var body: some View {
        NavigationStack {
            List {
                Section("How do you want to switch exit nodes?") {
                    NavigationLink {
                        GuidedBatchBenchmarkView(
                            nodes: nodes,
                            runner: runner,
                            store: store,
                            sampleCount: configuration.sampleCount,
                            timeout: configuration.timeoutInterval
                        )
                    } label: {
                        Label("Switch Manually", systemImage: "hand.tap")
                    }

                    Button {
                        ShortcutBatchOrchestrator.shared.shortcutName = shortcutName
                        startAutomatedBatch()
                    } label: {
                        Label("Automate via Shortcuts", systemImage: "wand.and.stars")
                    }
                }

                Section("Shortcuts Configuration") {
                    HStack {
                        Text("Shortcut Name")
                        Spacer()
                        TextField("Shortcut Name", text: $shortcutName)
                            .multilineTextAlignment(.trailing)
                            .disableAutocorrection(true)
                            .autocapitalization(.none)
                    }
                }

                Section {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("About Shortcuts Automation")
                            .font(.headline)
                        Text(
                            "This opens the Shortcuts app for each exit node. " +
                                "Your Shortcut must switch the exit node and then return to this app. " +
                                "Keep your device unlocked throughout the process."
                        )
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

    private func startAutomatedBatch() {
        dismiss()
        ShortcutBatchOrchestrator.shared.startBatch(
            nodes: nodes,
            configuration: configuration
        )
    }
}
