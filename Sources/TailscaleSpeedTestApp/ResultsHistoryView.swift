import SwiftUI
import TailscaleSpeedTestCore

struct ResultsHistoryView: View {
    @State private var model: ResultsHistoryModel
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
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !query.isEmpty else { return model.batches }
        return model.batches.filter { batch in
            let dateMatch = batch.createdAt.formatted().lowercased().contains(query)
            let nameMatch = batch.runs.contains { run in
                batch.displayName(for: run.exitNodeID).lowercased().contains(query)
            }
            return dateMatch || nameMatch
        }
    }

    var body: some View {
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
                    if let summary = model.aggregateSummary {
                        DisclosureGroup(isExpanded: $expandedSummary) {
                            SortableSummaryTable(aggregate: summary, nodeNames: nodeNames)
                        } label: {
                            Text("Historical Summary")
                                .font(.headline)
                        }
                    }

                    DisclosureGroup(isExpanded: $expandedRuns) {
                        if filteredBatches.isEmpty {
                            ContentUnavailableView.search(text: searchText)
                        } else {
                            ForEach(filteredBatches) { batch in
                                NavigationLink(value: batch) {
                                    BatchHistoryRow(batch: batch)
                                }
                            }
                            .onDelete { indexSet in
                                let ids = indexSet.compactMap { index in
                                    filteredBatches.indices.contains(index) ? filteredBatches[index].id : nil
                                }
                                Task {
                                    for id in ids {
                                        await model.deleteBatch(id: id)
                                    }
                                }
                            }
                        }
                    } label: {
                        Text("Runs")
                            .font(.headline)
                    }
                }
                .searchable(text: $searchText, prompt: "Search by date or node")
                .refreshable {
                    await model.loadBatches()
                }
            }
        }
        .navigationTitle("History")
        .toolbar {
            if let summary = model.aggregateSummary {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        shareSummary(summary)
                    } label: {
                        Image(systemName: "square.and.arrow.up")
                    }
                    .accessibilityLabel("Share Summary CSV")
                }
            }
        }
        .task {
            await model.loadBatches()
        }
        .alert(
            "Error",
            isPresented: Binding(
                get: { model.error != nil },
                set: { if !$0 { model.error = nil } }
            )
        ) {
            Button("OK", role: .cancel) {}
        } message: {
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
            return "\(batch.runs.count) nodes · \(batch.testServer)"
        }
        if let run = batch.runs.first {
            return "\(batch.displayName(for: run.exitNodeID)) · \(batch.testServer)"
        }
        return "Benchmark"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(batch.createdAt, style: .date)
                    .font(.headline)
                Text(batch.createdAt, style: .time)
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .truncationMode(.middle)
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
                LabeledContent("Date", value: batch.createdAt.formatted(date: .abbreviated, time: .shortened))
                LabeledContent("Server") {
                    Text(batch.testServer)
                        .font(.footnote.monospaced())
                        .foregroundStyle(.secondary)
                }
                LabeledContent("Nodes Tested") {
                    Text("\(batch.runs.count)")
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                }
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
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    shareBatch(batch)
                } label: {
                    Image(systemName: "square.and.arrow.up")
                }
                .accessibilityLabel("Share Run CSV")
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
        VStack(alignment: .leading, spacing: 4) {
            Text(batch.displayName(for: run.exitNodeID))
                .font(.headline)
            HStack(spacing: 12) {
                if let downloadValue = run.aggregate.averageDownloadMbps {
                    Label(String(format: "%.1f", downloadValue), systemImage: "arrow.down")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(AppTheme.download)
                }
                if let uploadValue = run.aggregate.averageUploadMbps {
                    Label(String(format: "%.1f", uploadValue), systemImage: "arrow.up")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(AppTheme.upload)
                }
                if let latencyValue = run.aggregate.averageLatencyMs {
                    Label(String(format: "%.0f ms", latencyValue), systemImage: "clock")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(AppTheme.latency)
                }
            }
        }
        .padding(.vertical, 4)
    }
}

private enum SummarySortColumn {
    case node
    case download
    case range
    case downloadCV
    case upload
    case ping
    case pingCV
}

private struct SortableSummaryTable: View {
    let aggregate: BenchmarkBatchAggregate
    let nodeNames: [String: String]
    @State private var sortColumn: SummarySortColumn = .download
    @State private var sortDirection: SortDirection = .descending

    private var sortedStats: [BenchmarkBatchAggregate.NodeStats] {
        aggregate.nodeStats.sorted {
            let comparison: Bool = switch sortColumn {
            case .node:
                displayName(for: $0.nodeID) < displayName(for: $1.nodeID)
            case .download:
                $0.averageDownloadMbps < $1.averageDownloadMbps
            case .range:
                ($0.maxDownloadMbps - $0.minDownloadMbps) < ($1.maxDownloadMbps - $1.minDownloadMbps)
            case .downloadCV:
                $0.downloadCV < $1.downloadCV
            case .upload:
                $0.averageUploadMbps < $1.averageUploadMbps
            case .ping:
                $0.averageLatencyMs < $1.averageLatencyMs
            case .pingCV:
                $0.latencyCV < $1.latencyCV
            }
            return sortDirection == .ascending ? comparison : !comparison
        }
    }

    var body: some View {
        ScrollView(.horizontal, showsIndicators: true) {
            Grid(alignment: .leading, horizontalSpacing: 14, verticalSpacing: 8) {
                GridRow {
                    sortableHeader("Node", column: .node)
                    sortableHeader("Avg ↓", column: .download)
                    sortableHeader("↓ Range", column: .range)
                    sortableHeader("↓ CV", column: .downloadCV)
                    sortableHeader("Avg ↑", column: .upload)
                    sortableHeader("Avg Ping", column: .ping)
                    sortableHeader("Ping CV", column: .pingCV)
                }
                .foregroundStyle(.secondary)

                Divider()

                ForEach(sortedStats, id: \.nodeID) { stats in
                    GridRow {
                        Text(displayName(for: stats.nodeID))
                            .font(.subheadline.monospaced())
                        Text(String(format: "%.1f", stats.averageDownloadMbps))
                            .font(.subheadline.monospacedDigit())
                            .foregroundStyle(AppTheme.download)
                        Text("\(Int(stats.minDownloadMbps))–\(Int(stats.maxDownloadMbps))")
                            .font(.subheadline.monospacedDigit())
                        Text(String(format: "%.0f%%", stats.downloadCV))
                            .font(.subheadline.monospacedDigit())
                        Text(String(format: "%.1f", stats.averageUploadMbps))
                            .font(.subheadline.monospacedDigit())
                            .foregroundStyle(AppTheme.upload)
                        Text(String(format: "%.0f ms", stats.averageLatencyMs))
                            .font(.subheadline.monospacedDigit())
                            .foregroundStyle(AppTheme.latency)
                        Text(String(format: "%.0f%%", stats.latencyCV))
                            .font(.subheadline.monospacedDigit())
                    }
                }
            }
            .padding(.vertical, 4)
        }
    }

    private func displayName(for nodeID: ExitNodeIdentifier) -> String {
        nodeNames[nodeID.rawValue] ?? nodeID.rawValue
    }

    private func sortableHeader(_ title: String, column: SummarySortColumn) -> some View {
        Button {
            if sortColumn == column {
                sortDirection.toggle()
            } else {
                sortColumn = column
                sortDirection = column == .node || column == .ping ? .ascending : .descending
            }
        } label: {
            HStack(spacing: 4) {
                Text(title).font(.caption.bold())
                if sortColumn == column {
                    Image(systemName: sortDirection == .ascending ? "chevron.up" : "chevron.down")
                        .font(.caption2)
                }
            }
        }
        .buttonStyle(.plain)
        .accessibilityValue(
            sortColumn == column
                ? (sortDirection == .ascending ? "sorted ascending" : "sorted descending")
                : "not sorted"
        )
    }
}
