import SwiftUI
import TailscaleSpeedTestCore

struct ResultsHistoryView: View {
    @State private var model: ResultsHistoryModel
    @State private var showSummary = false
    @State private var showingShareSheet = false
    @State private var shareItems: [Any] = []
    @State private var expandedSummary = true
    @State private var expandedRuns = true
    @State private var searchText = ""

    init(model: ResultsHistoryModel) {
        _model = State(initialValue: model)
    }

    private var nodeNames: [String: String] {
        model.batches.reduce(into: [String: String]()) { result, batch in
            for (id, name) in batch.nodeNames {
                result[id] = name
            }
        }
    }

    private var filteredBatches: [BenchmarkBatch] {
        if searchText.isEmpty { return model.batches }
        let query = searchText.lowercased()
        return model.batches.filter { batch in
            let dateMatch = batch.createdAt.formatted().lowercased().contains(query)
            let nameMatch = batch.runs.contains { run in
                let name = batch.displayName(for: run.exitNodeID).lowercased()
                return name.contains(query)
            }
            return dateMatch || nameMatch
        }
    }

    var body: some View {
        NavigationStack {
            Group {
                if model.isLoading {
                    ProgressView("Loading results...")
                } else if model.batches.isEmpty {
                    ContentUnavailableView(
                        "No Results",
                        systemImage: "clock.arrow.circlepath",
                        description: Text("Run a benchmark to see results here.")
                    )
                } else {
                    List {
                        if showSummary, let summary = model.aggregateSummary {
                            DisclosureGroup(
                                isExpanded: $expandedSummary
                            ) {
                                SortableSummaryTable(aggregate: summary, nodeNames: nodeNames)
                            } label: {
                                Text("Historical Summary")
                            }
                        }

                        DisclosureGroup(
                            isExpanded: $expandedRuns
                        ) {
                            ForEach(filteredBatches) { batch in
                                NavigationLink(value: batch) {
                                    BatchHistoryRow(batch: batch)
                                }
                            }
                            .onDelete { indexSet in
                                for index in indexSet {
                                    let batch = filteredBatches[index]
                                    Task { await model.deleteBatch(id: batch.id) }
                                }
                            }
                        } label: {
                            Text("Runs")
                        }
                    }
                    .searchable(text: $searchText, prompt: "Search by date or node")
                }
            }
            .navigationTitle("History")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(showSummary ? "Hide Summary" : "Show Summary") {
                        showSummary.toggle()
                    }
                }
                if showSummary, let summary = model.aggregateSummary {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button {
                            shareSummary(summary)
                        } label: {
                            Image(systemName: "square.and.arrow.up")
                        }
                    }
                }
            }
            .task {
                await model.loadBatches()
            }
            .alert("Error", isPresented: .init(
                get: { model.error != nil },
                set: { if !$0 { model.error = nil } }
            )) {
                Text(model.error ?? "")
            }
            .navigationDestination(for: BenchmarkBatch.self) { batch in
                BatchDetailView(batch: batch)
            }
            .overlay {
                if showingShareSheet {
                    ShareSheet(items: shareItems, isPresented: $showingShareSheet)
                }
            }
        }
    }

    private func shareSummary(_ aggregate: BenchmarkBatchAggregate) {
        guard let url = BenchmarkExporter().writeSummaryCSV(aggregate, nodeNames: nodeNames) else { return }
        shareItems = [url]
        showingShareSheet = true
    }
}

private struct BatchHistoryRow: View {
    let batch: BenchmarkBatch

    private var label: String {
        if batch.runs.count > 1 {
            return "All Exit Nodes"
        }
        if let run = batch.runs.first {
            return batch.displayName(for: run.exitNodeID)
        }
        return "Benchmark"
    }

    var body: some View {
        VStack(alignment: .leading) {
            HStack {
                Text(batch.createdAt, style: .date)
                    .font(.headline)
                Text(batch.createdAt, style: .time)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(.vertical, 4)
    }
}

private struct BatchDetailView: View {
    let batch: BenchmarkBatch
    @State private var showingShareSheet = false
    @State private var shareItems: [Any] = []

    var body: some View {
        Form {
            Section("Overview") {
                LabeledContent("Date", value: batch.createdAt.formatted())
                LabeledContent("Server", value: batch.testServer)
                LabeledContent("Nodes Tested", value: "\(batch.runs.count)")
            }

            Section("Comparison") {
                SortableBatchComparisonTable(batch: batch)
            }

            Section("Node Details") {
                ForEach(batch.runs) { run in
                    NavigationLink(value: run) {
                        RunHistoryRow(batch: batch, run: run)
                    }
                }
            }
        }
        .navigationTitle("Benchmark Run")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    shareBatch(batch)
                } label: {
                    Image(systemName: "square.and.arrow.up")
                }
            }
        }
        .navigationDestination(for: BenchmarkRun.self) { run in
            RunDetailView(run: run)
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
}

private struct RunHistoryRow: View {
    let batch: BenchmarkBatch
    let run: BenchmarkRun

    var body: some View {
        VStack(alignment: .leading) {
            Text(batch.displayName(for: run.exitNodeID))
                .font(.headline)
            HStack {
                if let downloadValue = run.aggregate.averageDownloadMbps {
                    Label(String(format: "↓ %.1f", downloadValue), systemImage: "arrow.down")
                        .font(.caption)
                }
                if let uploadValue = run.aggregate.averageUploadMbps {
                    Label(String(format: "↑ %.1f", uploadValue), systemImage: "arrow.up")
                        .font(.caption)
                }
                if let latencyValue = run.aggregate.averageLatencyMs {
                    Label(String(format: "⏱ %.0fms", latencyValue), systemImage: "clock")
                        .font(.caption)
                }
            }
            .foregroundStyle(.secondary)
        }
        .padding(.vertical, 4)
    }
}

private struct SortableSummaryTable: View {
    let aggregate: BenchmarkBatchAggregate
    let nodeNames: [String: String]
    @State private var sortColumn: SortColumn = .node
    @State private var sortDirection: SortDirection = .ascending

    private var sortedStats: [BenchmarkBatchAggregate.NodeStats] {
        aggregate.nodeStats.sorted {
            let comparison: Bool
            switch sortColumn {
            case .node:
                comparison = displayName(for: $0.nodeID) < displayName(for: $1.nodeID)
            case .download:
                comparison = $0.averageDownloadMbps < $1.averageDownloadMbps
            case .upload:
                comparison = $0.averageUploadMbps < $1.averageUploadMbps
            case .ping:
                comparison = $0.averageLatencyMs < $1.averageLatencyMs
            }
            return sortDirection == .ascending ? comparison : !comparison
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Grid(alignment: .leading, horizontalSpacing: 12, verticalSpacing: 8) {
                GridRow {
                    sortableHeader("Node", column: .node)
                    sortableHeader("Avg ↓", column: .download)
                    sortableHeader("↓ Range", column: .node)
                    sortableHeader("↓ CV", column: .download)
                    sortableHeader("Avg ↑", column: .upload)
                    sortableHeader("Avg Ping", column: .ping)
                    sortableHeader("Ping CV", column: .ping)
                }
                .foregroundStyle(.secondary)

                Divider()

                ForEach(sortedStats, id: \.nodeID) { stats in
                    GridRow {
                        Text(displayName(for: stats.nodeID))
                            .font(.system(.body, design: .monospaced))
                        Text(String(format: "%.1f", stats.averageDownloadMbps))
                        Text("\(Int(stats.minDownloadMbps))–\(Int(stats.maxDownloadMbps))")
                        Text(String(format: "%.0f%%", stats.downloadCV))
                        Text(String(format: "%.1f", stats.averageUploadMbps))
                        Text(String(format: "%.0fms", stats.averageLatencyMs))
                        Text(String(format: "%.0f%%", stats.latencyCV))
                    }
                }
            }
        }
    }

    private func displayName(for nodeID: ExitNodeIdentifier) -> String {
        nodeNames[nodeID.rawValue] ?? nodeID.rawValue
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
}
