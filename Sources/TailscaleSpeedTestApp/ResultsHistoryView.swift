import SwiftUI
import TailscaleSpeedTestCore

struct ResultsHistoryView: View {
    @State private var model: ResultsHistoryModel
    @State private var showingShareSheet = false
    @State private var shareItems: [Any] = []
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
                        Section("Historical Summary") {
                            SortableSummaryTable(aggregate: summary, nodeNames: nodeNames)
                        }
                    }

                    Section("Runs") {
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
        VStack(alignment: .leading, spacing: 6) {
            Text(batch.displayName(for: run.exitNodeID))
                .font(.headline)
            HStack(spacing: 14) {
                if let downloadValue = run.aggregate.averageDownloadMbps {
                    metricChip(
                        String(format: "%.1f", downloadValue),
                        systemImage: "arrow.down",
                        color: AppTheme.download
                    )
                }
                if let uploadValue = run.aggregate.averageUploadMbps {
                    metricChip(String(format: "%.1f", uploadValue), systemImage: "arrow.up", color: AppTheme.upload)
                }
                if let latencyValue = run.aggregate.averageLatencyMs {
                    metricChip(String(format: "%.0f ms", latencyValue), systemImage: "clock", color: AppTheme.latency)
                }
            }
        }
        .padding(.vertical, 4)
    }

    private func metricChip(_ text: String, systemImage: String, color: Color) -> some View {
        HStack(spacing: 3) {
            Image(systemName: systemImage)
            Text(text)
        }
        .font(.caption.monospacedDigit().weight(.medium))
        .foregroundStyle(color)
    }
}
