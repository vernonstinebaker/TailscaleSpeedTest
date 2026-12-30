import SwiftUI
import TailscaleSpeedTestCore
import UIKit

struct BenchmarkConfigView: View {
    @State private var model: BenchmarkConfigModel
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

    private var targetHost: String {
        UserDefaults.benchmarkHost(from: model.currentServerURL)
    }

    private var excludedHostNodes: [ExitNode] {
        guard let url = URL(string: model.currentServerURL) else { return [] }
        return listModel.nodes.filter { BenchmarkTargetResolver.isNodeMatchingTargetHost($0, targetURL: url) }
    }

    private var eligibleNodes: [ExitNode] {
        let excludedIDs = Set(excludedHostNodes.map(\.id))
        return listModel.nodes.filter { !excludedIDs.contains($0.id) }
    }

    var body: some View {
        Form {
            Section("Target") {
                LabeledContent("Server") {
                    Text(targetHost)
                        .font(.footnote.monospaced())
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                }
                LabeledContent("Eligible Nodes") {
                    Text("\(eligibleNodes.count)")
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                }
                if !excludedHostNodes.isEmpty {
                    let names = excludedHostNodes.map(\.displayName).joined(separator: ", ")
                    Label("Excluding benchmark host: \(names)", systemImage: "info.circle")
                        .font(.caption)
                        .foregroundStyle(.secondary)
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

            Section {
                Button {
                    showingOptions = true
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "speedometer")
                        Text("Benchmark All Exit Nodes")
                            .fontWeight(.semibold)
                    }
                    .foregroundStyle(eligibleNodes.isEmpty ? Color.secondary : AppTheme.onAccent)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
                }
                .buttonStyle(.borderedProminent)
                .disabled(eligibleNodes.isEmpty || ShortcutBatchOrchestrator.shared.phase != .idle)
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets(top: 4, leading: 0, bottom: 4, trailing: 0))
            } footer: {
                if listModel.nodes.isEmpty {
                    Text("Add or import at least one exit node in the Nodes tab to start a benchmark.")
                } else {
                    Text("Choose Guided Manual switching or Shortcuts automation on the next step.")
                }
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
                        .foregroundStyle(AppTheme.failure)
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
                    .accessibilityLabel("Share Benchmark CSV")
                }
            }
        }
        .task {
            await listModel.loadNodes()
        }
        .sheet(isPresented: $showingOptions) {
            BatchBenchmarkOptionsSheet(
                nodes: eligibleNodes,
                runner: runner,
                store: store,
                configuration: BenchmarkConfiguration(
                    targetStrategy: .fixed(identifier: model.currentServerURL),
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

    @ViewBuilder private var automatedBatchSection: some View {
        switch ShortcutBatchOrchestrator.shared.phase {
        case .idle:
            EmptyView()

        case let .waitingForSwitch(nodeName, current, total):
            Section("Automated Batch") {
                HStack {
                    Text("Switching to \(nodeName)")
                    Spacer()
                    Text("\(current)/\(total)")
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                }
                ProgressView(value: Double(max(current - 1, 0)), total: Double(max(total, 1)))
                Button("Cancel", role: .destructive) {
                    ShortcutBatchOrchestrator.shared.cancel()
                }
            }

        case let .benchmarking(nodeName, current, total):
            Section("Automated Batch") {
                HStack {
                    Text("Benchmarking \(nodeName)")
                    Spacer()
                    Text("\(current)/\(total)")
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                }
                ProgressView(value: Double(current), total: Double(max(total, 1)))
                Button("Cancel", role: .destructive) {
                    ShortcutBatchOrchestrator.shared.cancel()
                }
            }

        case let .complete(batch):
            Section("Automated Batch Complete") {
                Text("\(batch.runs.count) node(s) benchmarked")
                    .monospacedDigit()
                Button("Dismiss") {
                    ShortcutBatchOrchestrator.shared.phase = .idle
                }
            }

        case let .failed(message):
            Section("Automated Batch Failed") {
                Text(message)
                    .foregroundStyle(AppTheme.failure)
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

    @Environment(\.dismiss)
    private var dismiss

    @State private var shortcutName = ShortcutBatchOrchestrator.shared.shortcutName
    @State private var copiedNodeList = false

    var body: some View {
        NavigationStack {
            List {
                Section("How do you want to switch exit nodes?") {
                    NavigationLink {
                        GuidedBatchBenchmarkView(
                            nodes: nodes,
                            runner: runner,
                            store: store,
                            configuration: configuration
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
                    .disabled(shortcutName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }

                Section("Shortcuts Configuration") {
                    HStack {
                        Text("Shortcut Name")
                        Spacer()
                        TextField("Shortcut Name", text: $shortcutName)
                            .multilineTextAlignment(.trailing)
                            .autocorrectionDisabled()
                            .textInputAutocapitalization(.never)
                    }

                    Button {
                        copyNodeList()
                    } label: {
                        Label(
                            copiedNodeList ? "Copied Node List" : "Copy Node List",
                            systemImage: copiedNodeList ? "checkmark" : "doc.on.doc"
                        )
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
                    Button("Done") { dismiss() }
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

    private func copyNodeList() {
        let lines = nodes.map { node in
            [node.displayName, node.id.rawValue, node.tailscaleIP ?? ""].joined(separator: "\t")
        }
        UIPasteboard.general.string = lines.joined(separator: "\n")
        copiedNodeList = true
    }
}
