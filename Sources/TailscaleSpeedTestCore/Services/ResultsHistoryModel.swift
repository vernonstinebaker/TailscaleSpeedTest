import Foundation

@MainActor
@Observable
public class ResultsHistoryModel {
    public var batches: [BenchmarkBatch] = []
    public var isLoading = false
    public var error: String?

    private let store: ResultsStore

    public init(store: ResultsStore) {
        self.store = store
    }

    public func loadBatches() async {
        isLoading = true
        error = nil
        do {
            batches = try await store.listBatches()
        } catch {
            self.error = error.localizedDescription
        }
        isLoading = false
    }

    public func deleteBatch(id: UUID) async {
        do {
            try await store.deleteBatch(id: id)
            batches.removeAll { $0.id == id }
        } catch {
            self.error = error.localizedDescription
        }
    }

    public var aggregateSummary: BenchmarkBatchAggregate? {
        guard !batches.isEmpty else { return nil }
        // Combine all runs across batches per node
        let allRuns = batches.flatMap(\.runs)
        let runsByNode = Dictionary(grouping: allRuns, by: \.exitNodeID)

        let combinedRuns = runsByNode.map { (_, runs) in
            BenchmarkRun(
                exitNodeID: runs[0].exitNodeID,
                configuration: runs[0].configuration,
                samples: runs.flatMap(\.samples),
                verificationState: .verified,
                createdAt: runs[0].createdAt
            )
        }

        let combinedBatch = BenchmarkBatch(
            testServer: batches[0].testServer,
            configuration: batches[0].configuration,
            runs: combinedRuns
        )

        return combinedBatch.aggregate
    }
}
