import Foundation
@testable import TailscaleSpeedTestCore
import Testing

@MainActor
@Test
func historyModelLoadsRuns() async throws {
    let store = InMemoryResultsStore()
    let model = ResultsHistoryModel(store: store)

    let run = BenchmarkRun(
        exitNodeID: ExitNodeIdentifier(rawValue: "n1"),
        configuration: .init(
            targetStrategy: .fixed(identifier: "https://example.com"),
            sampleCount: 1,
            timeoutInterval: 30
        ),
        samples: [],
        verificationState: .unknown,
        createdAt: Date(timeIntervalSince1970: 100)
    )
    try await store.saveRun(run)

    await model.loadRuns()
    #expect(model.runs.count == 1)
    #expect(model.isLoading == false)
}

@MainActor
@Test
func historyModelLoadsEmpty() async {
    let store = InMemoryResultsStore()
    let model = ResultsHistoryModel(store: store)

    await model.loadRuns()
    #expect(model.runs.isEmpty)
}

@MainActor
@Test
func historyModelDeletesRun() async throws {
    let store = InMemoryResultsStore()
    let model = ResultsHistoryModel(store: store)

    let run = BenchmarkRun(
        exitNodeID: ExitNodeIdentifier(rawValue: "n1"),
        configuration: .init(
            targetStrategy: .fixed(identifier: "https://example.com"),
            sampleCount: 1,
            timeoutInterval: 30
        ),
        samples: [],
        verificationState: .unknown,
        createdAt: Date(timeIntervalSince1970: 100)
    )
    try await store.saveRun(run)
    await model.loadRuns()
    #expect(model.runs.count == 1)

    await model.deleteRun(id: run.id)
    #expect(model.runs.isEmpty)
}

@MainActor
@Test
func historyModelSetsLoadingState() async {
    let store = InMemoryResultsStore()
    let model = ResultsHistoryModel(store: store)

    #expect(model.isLoading == false)
    await model.loadRuns()
    #expect(model.isLoading == false)
}
