import SwiftUI
import TailscaleSpeedTestCore

struct ResultsHistoryView: View {
    @State private var model: ResultsHistoryModel

    init(model: ResultsHistoryModel) {
        _model = State(initialValue: model)
    }

    var body: some View {
        Group {
            if model.isLoading {
                ProgressView("Loading results...")
            } else if model.runs.isEmpty {
                ContentUnavailableView(
                    "No Results",
                    systemImage: "clock.arrow.circlepath",
                    description: Text("Run a benchmark to see results here.")
                )
            } else {
                List {
                    ForEach(model.runs) { run in
                        NavigationLink(value: run) {
                            RunHistoryRow(run: run)
                        }
                    }
                    .onDelete { indexSet in
                        for index in indexSet {
                            let run = model.runs[index]
                            Task { await model.deleteRun(id: run.id) }
                        }
                    }
                }
            }
        }
        .navigationTitle("History")
        .task {
            await model.loadRuns()
        }
        .alert("Error", isPresented: .init(
            get: { model.error != nil },
            set: { if !$0 { model.error = nil } }
        )) {
            Text(model.error ?? "")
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
