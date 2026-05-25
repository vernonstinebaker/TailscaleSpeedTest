import Foundation

@MainActor
@Observable
public class ResultsHistoryModel {
    public var runs: [BenchmarkRun] = []
    public var isLoading = false
    public var error: String?

    private let store: ResultsStore

    public init(store: ResultsStore) {
        self.store = store
    }

    public func loadRuns() async {
        isLoading = true
        error = nil
        do {
            runs = try await store.listRuns()
        } catch {
            self.error = error.localizedDescription
        }
        isLoading = false
    }

    public func deleteRun(id: UUID) async {
        do {
            try await store.deleteRun(id: id)
            runs.removeAll { $0.id == id }
        } catch {
            self.error = error.localizedDescription
        }
    }
}
