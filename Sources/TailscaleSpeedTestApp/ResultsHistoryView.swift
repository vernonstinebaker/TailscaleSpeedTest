import SwiftUI
import TailscaleSpeedTestCore

struct ResultsHistoryView: View {
    @State private var model: ResultsHistoryModel
    @State private var showSummary = false

    init(model: ResultsHistoryModel) {
        _model = State(initialValue: model)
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
                            Section("Historical Summary") {
                                SummaryTable(aggregate: summary)
                            }
                        }

                        Section("Runs") {
                            ForEach(model.batches) { batch in
                                NavigationLink(value: batch) {
                                    BatchHistoryRow(batch: batch)
                                }
                            }
                            .onDelete { indexSet in
                                for index in indexSet {
                                    let batch = model.batches[index]
                                    Task { await model.deleteBatch(id: batch.id) }
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("History")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button(showSummary ? "Hide Summary" : "Show Summary") {
                        showSummary.toggle()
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
        }
    }
}

private struct BatchHistoryRow: View {
    let batch: BenchmarkBatch

    var body: some View {
        VStack(alignment: .leading) {
            Text(batch.createdAt, style: .date)
                .font(.headline)
            Text(batch.createdAt, style: .time)
                .font(.caption)
                .foregroundStyle(.secondary)
            HStack {
                Text("\(batch.runs.count) nodes")
                    .font(.caption)
                Text("•")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(batch.testServer)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 4)
    }
}

private struct BatchDetailView: View {
    let batch: BenchmarkBatch

    var body: some View {
        Form {
            Section("Overview") {
                LabeledContent("Date", value: batch.createdAt.formatted())
                LabeledContent("Server", value: batch.testServer)
                LabeledContent("Nodes Tested", value: "\(batch.runs.count)")
            }

            Section("Comparison") {
                BatchComparisonTable(batch: batch)
            }

            Section("Node Details") {
                ForEach(batch.runs) { run in
                    NavigationLink(value: run) {
                        RunHistoryRow(run: run)
                    }
                }
            }
        }
        .navigationTitle("Benchmark Run")
        .navigationDestination(for: BenchmarkRun.self) { run in
            RunDetailView(run: run)
        }
    }
}

private struct RunHistoryRow: View {
    let run: BenchmarkRun

    var body: some View {
        VStack(alignment: .leading) {
            Text(run.exitNodeID.rawValue)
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

private struct SummaryTable: View {
    let aggregate: BenchmarkBatchAggregate

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Grid(alignment: .leading, horizontalSpacing: 12, verticalSpacing: 8) {
                GridRow {
                    Text("Node").font(.caption).bold()
                    Text("Avg ↓").font(.caption).bold()
                    Text("↓ Range").font(.caption).bold()
                    Text("↓ CV").font(.caption).bold()
                    Text("Avg ↑").font(.caption).bold()
                    Text("Avg Ping").font(.caption).bold()
                    Text("Ping CV").font(.caption).bold()
                }
                .foregroundStyle(.secondary)

                Divider()

                ForEach(aggregate.nodeStats, id: \.nodeID) { stats in
                    GridRow {
                        Text(stats.nodeID.rawValue)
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

            if !aggregate.stabilityRankings.isEmpty {
                Divider()
                Text("Stability Rankings (by Download CV)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                ForEach(Array(aggregate.stabilityRankings.enumerated()), id: \.element.nodeID) { index, stats in
                    HStack {
                        Text("\(index + 1).")
                            .font(.caption)
                        Text(stats.nodeID.rawValue)
                        Spacer()
                        Text(String(format: "%.0f%% CV", stats.downloadCV))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
    }
}
