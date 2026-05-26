import SwiftUI
import TailscaleSpeedTestCore

struct BenchmarkConfigView: View {
    @State private var model: BenchmarkConfigModel
    @State private var availableNodes: [ExitNode] = []
    @State private var showingShareSheet = false
    @State private var shareItems: [Any] = []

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
                        SortableBatchComparisonTable(batch: batch)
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
            .sheet(isPresented: $showingShareSheet) {
                ShareSheet(items: shareItems, activities: nil)
            }
        }
    }

    private func shareBatch(_ batch: BenchmarkBatch) {
        let exporter = BenchmarkExporter()
        let csvData = exporter.exportBatch(batch, format: .csv)
        let jsonData = exporter.exportBatch(batch, format: .json)

        let csvURL = FileManager.default.temporaryDirectory.appendingPathComponent("benchmark.csv")
        let jsonURL = FileManager.default.temporaryDirectory.appendingPathComponent("benchmark.json")
        try? csvData.write(to: csvURL)
        try? jsonData.write(to: jsonURL)

        shareItems = [csvURL, jsonURL]
        showingShareSheet = true
    }
}

enum SortColumn: String, CaseIterable {
    case node, download, upload, ping
}

enum SortDirection {
    case ascending, descending

    mutating func toggle() {
        self = (self == .ascending) ? .descending : .ascending
    }
}

struct SortableBatchComparisonTable: View {
    let batch: BenchmarkBatch
    @State private var sortColumn: SortColumn = .node
    @State private var sortDirection: SortDirection = .ascending

    private var sortedRuns: [BenchmarkRun] {
        let runs = batch.runs
        return runs.sorted {
            let comparison: Bool
            switch sortColumn {
            case .node:
                comparison = batch.displayName(for: $0.exitNodeID) < batch.displayName(for: $1.exitNodeID)
            case .download:
                comparison = ($0.aggregate.averageDownloadMbps ?? 0) < ($1.aggregate.averageDownloadMbps ?? 0)
            case .upload:
                comparison = ($0.aggregate.averageUploadMbps ?? 0) < ($1.aggregate.averageUploadMbps ?? 0)
            case .ping:
                comparison = ($0.aggregate.averageLatencyMs ?? 0) < ($1.aggregate.averageLatencyMs ?? 0)
            }
            return sortDirection == .ascending ? comparison : !comparison
        }
    }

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
                    sortableHeader("Node", column: .node)
                    sortableHeader("↓ Mbps", column: .download)
                    sortableHeader("↑ Mbps", column: .upload)
                    sortableHeader("Ping", column: .ping)
                }
                .foregroundStyle(.secondary)

                Divider()

                ForEach(sortedRuns, id: \.exitNodeID) { run in
                    let agg = run.aggregate
                    GridRow {
                        Text(batch.displayName(for: run.exitNodeID))
                            .font(.system(.body, design: .monospaced))
                        Text(formatMbps(agg.averageDownloadMbps))
                        Text(formatMbps(agg.averageUploadMbps))
                        Text(formatMs(agg.averageLatencyMs))
                    }
                }
            }
        }
    }

    private func sortableHeader(_ title: String, column: SortColumn) -> some View {
        Button {
            if sortColumn == column {
                sortDirection.toggle()
            } else {
                sortColumn = column
                sortDirection = .ascending
            }
        } label: {
            HStack(spacing: 4) {
                Text(title).font(.caption).bold()
                if sortColumn == column {
                    Image(systemName: sortDirection == .ascending ? "chevron.up" : "chevron.down")
                        .font(.caption2)
                }
            }
        }
        .buttonStyle(.plain)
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
