import Foundation
@testable import TailscaleSpeedTestCore
import Testing

@MainActor
@Test
func historyModelLoadsBatches() async throws {
    let store = InMemoryResultsStore()
    let model = ResultsHistoryModel(store: store)

    let batch = BenchmarkBatch(
        testServer: "benchmark.example.com",
        configuration: .init(
            targetStrategy: .fixed(identifier: "https://example.com"),
            sampleCount: 1,
            timeoutInterval: 30
        ),
        runs: []
    )
    try await store.saveBatch(batch)

    await model.loadBatches()
    #expect(model.batches.count == 1)
    #expect(model.isLoading == false)
}

@MainActor
@Test
func historyModelLoadsEmpty() async {
    let store = InMemoryResultsStore()
    let model = ResultsHistoryModel(store: store)

    await model.loadBatches()
    #expect(model.batches.isEmpty)
}

@MainActor
@Test
func historyModelDeletesBatch() async throws {
    let store = InMemoryResultsStore()
    let model = ResultsHistoryModel(store: store)

    let batch = BenchmarkBatch(
        testServer: "benchmark.example.com",
        configuration: .init(
            targetStrategy: .fixed(identifier: "https://example.com"),
            sampleCount: 1,
            timeoutInterval: 30
        ),
        runs: []
    )
    try await store.saveBatch(batch)
    await model.loadBatches()
    #expect(model.batches.count == 1)

    await model.deleteBatch(id: batch.id)
    #expect(model.batches.isEmpty)
}

@MainActor
@Test
func historyModelSetsLoadingState() async {
    let store = InMemoryResultsStore()
    let model = ResultsHistoryModel(store: store)

    #expect(model.isLoading == false)
    await model.loadBatches()
    #expect(model.isLoading == false)
}
