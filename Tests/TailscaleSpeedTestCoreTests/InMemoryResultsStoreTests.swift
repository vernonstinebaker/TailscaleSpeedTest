import Foundation
@testable import TailscaleSpeedTestCore
import Testing

@Test
func emptyResultsStoreReturnsNoRuns() async throws {
    let store = InMemoryResultsStore()
    let runs = try await store.listRuns()
    #expect(runs.isEmpty)
}

@Test
func saveAndListRun() async throws {
    let store = InMemoryResultsStore()
    let run = makeRun()
    try await store.saveRun(run)
    let runs = try await store.listRuns()
    #expect(runs.count == 1)
    #expect(runs.first == run)
}

@Test
func saveMultipleRuns() async throws {
    let store = InMemoryResultsStore()
    try await store.saveRun(makeRun(exitNodeID: ExitNodeIdentifier(rawValue: "n1")))
    try await store.saveRun(makeRun(exitNodeID: ExitNodeIdentifier(rawValue: "n2")))
    let runs = try await store.listRuns()
    #expect(runs.count == 2)
}

@Test
func getRunById() async throws {
    let store = InMemoryResultsStore()
    let run = makeRun()
    try await store.saveRun(run)
    let fetched = try await store.run(id: run.id)
    #expect(fetched == run)
}

@Test
func getRunByIdNotFound() async throws {
    let store = InMemoryResultsStore()
    let fetched = try await store.run(id: UUID())
    #expect(fetched == nil)
}

@Test
func deleteRun() async throws {
    let store = InMemoryResultsStore()
    let run = makeRun()
    try await store.saveRun(run)
    try await store.deleteRun(id: run.id)
    let runs = try await store.listRuns()
    #expect(runs.isEmpty)
}

@Test
func deleteNonexistentRunDoesNotThrow() async throws {
    let store = InMemoryResultsStore()
    try await store.deleteRun(id: UUID())
    // Should not throw
}

@Test
func listRunsReturnsNewestFirst() async throws {
    let store = InMemoryResultsStore()
    let old = makeRun(createdAt: Date(timeIntervalSince1970: 100))
    let recent = makeRun(createdAt: Date(timeIntervalSince1970: 200))
    let newest = makeRun(createdAt: Date(timeIntervalSince1970: 300))
    try await store.saveRun(old)
    try await store.saveRun(recent)
    try await store.saveRun(newest)
    let runs = try await store.listRuns()
    #expect(runs.map(\.id) == [newest, recent, old].map(\.id))
}

private func makeRun(
    exitNodeID: ExitNodeIdentifier = ExitNodeIdentifier(rawValue: "n1"),
    createdAt: Date = Date(timeIntervalSince1970: 100)
) -> BenchmarkRun {
    let sample = BenchmarkSample(
        exitNodeID: exitNodeID,
        targetIdentifier: "t1",
        startedAt: Date(timeIntervalSince1970: 100),
        endedAt: Date(timeIntervalSince1970: 110),
        latencyMilliseconds: 30,
        downloadMbps: 100,
        uploadMbps: 25,
        outcome: .success
    )
    return BenchmarkRun(
        exitNodeID: exitNodeID,
        configuration: BenchmarkConfiguration(
            targetStrategy: .fixed(identifier: "t1"),
            sampleCount: 1,
            timeoutInterval: 30
        ),
        samples: [sample],
        verificationState: .verified,
        createdAt: createdAt
    )
}
