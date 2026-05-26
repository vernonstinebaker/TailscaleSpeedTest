import Foundation
import SwiftData
import TailscaleSpeedTestCore

public final class SwiftDataResultsStore: ResultsStore, @unchecked Sendable {
    private let container: ModelContainer

    public init() throws {
        let schema = Schema([PersistedBatch.self])
        let config = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)
        container = try ModelContainer(for: schema, configurations: [config])
    }

    public func listRuns() async throws -> [BenchmarkRun] {
        let batches = try await listBatches()
        return batches.flatMap(\.runs).sorted { $0.createdAt > $1.createdAt }
    }

    public func run(id: UUID) async throws -> BenchmarkRun? {
        let batches = try await listBatches()
        for batch in batches {
            if let run = batch.runs.first(where: { $0.id == id }) {
                return run
            }
        }
        return nil
    }

    public func saveRun(_ run: BenchmarkRun) async throws {
        // Single runs are saved as batches for consistency
        let server: String
        switch run.configuration.targetStrategy {
        case let .fixed(identifier):
            server = identifier
        case .dynamic:
            server = "dynamic"
        }
        let batch = BenchmarkBatch(
            testServer: server,
            configuration: run.configuration,
            runs: [run],
            nodeNames: [:]
        )
        try await saveBatch(batch)
    }

    public func deleteRun(id: UUID) async throws {
        try await deleteBatch(id: id)
    }

    public func listBatches() async throws -> [BenchmarkBatch] {
        let context = ModelContext(container)
        let descriptor = FetchDescriptor<PersistedBatch>(
            sortBy: [SortDescriptor(\.createdAt, order: .reverse)]
        )
        let persisted = try context.fetch(descriptor)
        return try persisted.map { try $0.benchmarkBatch() }
    }

    public func batch(id: UUID) async throws -> BenchmarkBatch? {
        let context = ModelContext(container)
        let descriptor = FetchDescriptor<PersistedBatch>(
            predicate: #Predicate { $0.id == id }
        )
        guard let persisted = try context.fetch(descriptor).first else { return nil }
        return try persisted.benchmarkBatch()
    }

    public func saveBatch(_ batch: BenchmarkBatch) async throws {
        let context = ModelContext(container)

        // Delete existing batch with same ID to avoid duplicates
        let deleteDescriptor = FetchDescriptor<PersistedBatch>(
            predicate: #Predicate { $0.id == batch.id }
        )
        if let existing = try context.fetch(deleteDescriptor).first {
            context.delete(existing)
        }

        let persisted = try PersistedBatch(batch: batch)
        context.insert(persisted)
        try context.save()
    }

    public func deleteBatch(id: UUID) async throws {
        let context = ModelContext(container)
        let descriptor = FetchDescriptor<PersistedBatch>(
            predicate: #Predicate { $0.id == id }
        )
        if let batch = try context.fetch(descriptor).first {
            context.delete(batch)
            try context.save()
        }
    }
}
