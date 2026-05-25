import Foundation

public final actor JSONFileResultsStore: ResultsStore {
    private var runs: [UUID: BenchmarkRun] = [:]
    private let url: URL
    private let encoder: JSONEncoder
    private let decoder: JSONDecoder

    public init(url: URL) throws {
        self.url = url
        encoder = JSONEncoder()
        decoder = JSONDecoder()
        if FileManager.default.fileExists(atPath: url.path) {
            let data = try Data(contentsOf: url)
            let items = try decoder.decode([BenchmarkRun].self, from: data)
            for run in items {
                runs[run.id] = run
            }
        }
    }

    private func save() throws {
        let items = Array(runs.values)
        let data = try encoder.encode(items)
        try data.write(to: url, options: .atomic)
    }

    public func listRuns() async throws -> [BenchmarkRun] {
        runs.values.sorted { $0.createdAt > $1.createdAt }
    }

    public func run(id: UUID) async throws -> BenchmarkRun? {
        runs[id]
    }

    public func saveRun(_ run: BenchmarkRun) async throws {
        runs[run.id] = run
        try save()
    }

    public func deleteRun(id: UUID) async throws {
        runs[id] = nil
        try save()
    }
}
