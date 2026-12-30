import Foundation
import SwiftData
import TailscaleSpeedTestCore

public final class SwiftDataResultsStore: ResultsStore, Sendable {
    private let container: ModelContainer

    public init() throws {
        if let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first {
            try FileManager.default.createDirectory(at: appSupport, withIntermediateDirectories: true)
        }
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
        let server: String = switch run.configuration.targetStrategy {
        case let .fixed(identifier):
            UserDefaults.benchmarkHost(from: identifier)
        case .dynamic:
            "dynamic"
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
        let batches = try await listBatches()
        for batch in batches where batch.runs.contains(where: { $0.id == id }) {
            let remaining = batch.runs.filter { $0.id != id }
            if remaining.isEmpty {
                try await deleteBatch(id: batch.id)
            } else {
                let updated = BenchmarkBatch(
                    id: batch.id,
                    createdAt: batch.createdAt,
                    testServer: batch.testServer,
                    configuration: batch.configuration,
                    runs: remaining,
                    nodeNames: batch.nodeNames
                )
                try await saveBatch(updated)
            }
        }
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
