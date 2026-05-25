import Foundation
@testable import TailscaleSpeedTestCore
import Testing

private func jsonFileURL() -> URL {
    URL(fileURLWithPath: NSTemporaryDirectory())
        .appendingPathComponent(UUID().uuidString)
        .appendingPathExtension("json")
}

private func makeNode(
    id: String = "n1",
    name: String = "Node 1",
    source: ExitNodeSource = .manual,
    createdAt: Date = Date(timeIntervalSince1970: 100),
    updatedAt: Date = Date(timeIntervalSince1970: 100)
) -> ExitNode {
    ExitNode(
        id: ExitNodeIdentifier(rawValue: id),
        displayName: name,
        source: source,
        createdAt: createdAt,
        updatedAt: updatedAt
    )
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

// MARK: - JSONFileExitNodeRepository Tests

@Test
func fileRepoEmptyListReturnsNoNodes() async throws {
    let url = jsonFileURL()
    defer { try? FileManager.default.removeItem(at: url) }
    let repo = try JSONFileExitNodeRepository(url: url)
    let nodes = try await repo.listNodes()
    #expect(nodes.isEmpty)
}

@Test
func fileRepoSaveAndListNode() async throws {
    let url = jsonFileURL()
    defer { try? FileManager.default.removeItem(at: url) }
    let repo = try JSONFileExitNodeRepository(url: url)
    let node = makeNode()
    try await repo.saveNode(node)
    let nodes = try await repo.listNodes()
    #expect(nodes.count == 1)
    #expect(nodes.first == node)
}

@Test
func fileRepoGetNodeById() async throws {
    let url = jsonFileURL()
    defer { try? FileManager.default.removeItem(at: url) }
    let repo = try JSONFileExitNodeRepository(url: url)
    let node = makeNode()
    try await repo.saveNode(node)
    let fetched = try await repo.node(id: ExitNodeIdentifier(rawValue: "n1"))
    #expect(fetched == node)
}

@Test
func fileRepoGetNodeByIdNotFound() async throws {
    let url = jsonFileURL()
    defer { try? FileManager.default.removeItem(at: url) }
    let repo = try JSONFileExitNodeRepository(url: url)
    let fetched = try await repo.node(id: ExitNodeIdentifier(rawValue: "nonexistent"))
    #expect(fetched == nil)
}

@Test
func fileRepoUpdateNodeModifiesFields() async throws {
    let url = jsonFileURL()
    defer { try? FileManager.default.removeItem(at: url) }
    let repo = try JSONFileExitNodeRepository(url: url)
    let node = makeNode(name: "Old Name")
    try await repo.saveNode(node)
    let updated = makeNode(name: "New Name", updatedAt: Date(timeIntervalSince1970: 200))
    try await repo.updateNode(updated)
    let fetched = try await repo.node(id: ExitNodeIdentifier(rawValue: "n1"))
    #expect(fetched?.displayName == "New Name")
    #expect(fetched?.updatedAt == Date(timeIntervalSince1970: 200))
}

@Test
func fileRepoUpdateNodeNotFoundThrows() async throws {
    let url = jsonFileURL()
    defer { try? FileManager.default.removeItem(at: url) }
    let repo = try JSONFileExitNodeRepository(url: url)
    let node = makeNode()
    do {
        try await repo.updateNode(node)
        Issue.record("Expected error")
    } catch {
        #expect((error as? ExitNodeRepositoryError) == .nodeNotFound)
    }
}

@Test
func fileRepoDeleteNodeRemovesFromList() async throws {
    let url = jsonFileURL()
    defer { try? FileManager.default.removeItem(at: url) }
    let repo = try JSONFileExitNodeRepository(url: url)
    let node = makeNode()
    try await repo.saveNode(node)
    try await repo.deleteNode(id: ExitNodeIdentifier(rawValue: "n1"))
    let nodes = try await repo.listNodes()
    #expect(nodes.isEmpty)
}

@Test
func fileRepoDeleteNonexistentNodeDoesNotThrow() async throws {
    let url = jsonFileURL()
    defer { try? FileManager.default.removeItem(at: url) }
    let repo = try JSONFileExitNodeRepository(url: url)
    try await repo.deleteNode(id: ExitNodeIdentifier(rawValue: "ghost"))
}

@Test
func fileRepoSaveDuplicateNodeIdentifierThrows() async throws {
    let url = jsonFileURL()
    defer { try? FileManager.default.removeItem(at: url) }
    let repo = try JSONFileExitNodeRepository(url: url)
    let node = makeNode()
    try await repo.saveNode(node)
    let duplicate = makeNode(name: "Second")
    do {
        try await repo.saveNode(duplicate)
        Issue.record("Expected duplicate error")
    } catch {
        #expect((error as? ExitNodeRepositoryError) == .duplicateNode)
    }
}

@Test
func fileRepoListNodesReturnsSortedByName() async throws {
    let url = jsonFileURL()
    defer { try? FileManager.default.removeItem(at: url) }
    let repo = try JSONFileExitNodeRepository(url: url)
    let node1 = makeNode(id: "n3", name: "Charlie")
    let node2 = makeNode(id: "n1", name: "Alpha")
    let node3 = makeNode(id: "n2", name: "Bravo")
    try await repo.saveNode(node1)
    try await repo.saveNode(node2)
    try await repo.saveNode(node3)
    let nodes = try await repo.listNodes()
    #expect(nodes.map(\.displayName) == ["Alpha", "Bravo", "Charlie"])
}

@Test
func fileRepoPersistsDataAcrossInstances() async throws {
    let url = jsonFileURL()
    defer { try? FileManager.default.removeItem(at: url) }
    let repo1 = try JSONFileExitNodeRepository(url: url)
    let node = makeNode()
    try await repo1.saveNode(node)

    let repo2 = try JSONFileExitNodeRepository(url: url)
    let nodes = try await repo2.listNodes()
    #expect(nodes.count == 1)
    #expect(nodes.first?.id.rawValue == "n1")
}

@Test
func fileRepoStartupWithMissingFileIsEmpty() async throws {
    let url = jsonFileURL()
    defer { try? FileManager.default.removeItem(at: url) }
    let repo = try JSONFileExitNodeRepository(url: url)
    let nodes = try await repo.listNodes()
    #expect(nodes.isEmpty)
}

// MARK: - JSONFileResultsStore Tests

@Test
func fileStoreEmptyListReturnsNoRuns() async throws {
    let url = jsonFileURL()
    defer { try? FileManager.default.removeItem(at: url) }
    let store = try JSONFileResultsStore(url: url)
    let runs = try await store.listRuns()
    #expect(runs.isEmpty)
}

@Test
func fileStoreSaveAndListRun() async throws {
    let url = jsonFileURL()
    defer { try? FileManager.default.removeItem(at: url) }
    let store = try JSONFileResultsStore(url: url)
    let run = makeRun()
    try await store.saveRun(run)
    let runs = try await store.listRuns()
    #expect(runs.count == 1)
    #expect(runs.first == run)
}

@Test
func fileStoreSaveMultipleRuns() async throws {
    let url = jsonFileURL()
    defer { try? FileManager.default.removeItem(at: url) }
    let store = try JSONFileResultsStore(url: url)
    try await store.saveRun(makeRun(exitNodeID: ExitNodeIdentifier(rawValue: "n1")))
    try await store.saveRun(makeRun(exitNodeID: ExitNodeIdentifier(rawValue: "n2")))
    let runs = try await store.listRuns()
    #expect(runs.count == 2)
}

@Test
func fileStoreGetRunById() async throws {
    let url = jsonFileURL()
    defer { try? FileManager.default.removeItem(at: url) }
    let store = try JSONFileResultsStore(url: url)
    let run = makeRun()
    try await store.saveRun(run)
    let fetched = try await store.run(id: run.id)
    #expect(fetched == run)
}

@Test
func fileStoreGetRunByIdNotFound() async throws {
    let url = jsonFileURL()
    defer { try? FileManager.default.removeItem(at: url) }
    let store = try JSONFileResultsStore(url: url)
    let fetched = try await store.run(id: UUID())
    #expect(fetched == nil)
}

@Test
func fileStoreDeleteRun() async throws {
    let url = jsonFileURL()
    defer { try? FileManager.default.removeItem(at: url) }
    let store = try JSONFileResultsStore(url: url)
    let run = makeRun()
    try await store.saveRun(run)
    try await store.deleteRun(id: run.id)
    let runs = try await store.listRuns()
    #expect(runs.isEmpty)
}

@Test
func fileStoreDeleteNonexistentRunDoesNotThrow() async throws {
    let url = jsonFileURL()
    defer { try? FileManager.default.removeItem(at: url) }
    let store = try JSONFileResultsStore(url: url)
    try await store.deleteRun(id: UUID())
}

@Test
func fileStoreListRunsReturnsNewestFirst() async throws {
    let url = jsonFileURL()
    defer { try? FileManager.default.removeItem(at: url) }
    let store = try JSONFileResultsStore(url: url)
    let old = makeRun(createdAt: Date(timeIntervalSince1970: 100))
    let recent = makeRun(createdAt: Date(timeIntervalSince1970: 200))
    let newest = makeRun(createdAt: Date(timeIntervalSince1970: 300))
    try await store.saveRun(old)
    try await store.saveRun(recent)
    try await store.saveRun(newest)
    let runs = try await store.listRuns()
    #expect(runs.map(\.id) == [newest, recent, old].map(\.id))
}

@Test
func fileStorePersistsDataAcrossInstances() async throws {
    let url = jsonFileURL()
    defer { try? FileManager.default.removeItem(at: url) }
    let store1 = try JSONFileResultsStore(url: url)
    let run = makeRun()
    try await store1.saveRun(run)

    let store2 = try JSONFileResultsStore(url: url)
    let runs = try await store2.listRuns()
    #expect(runs.count == 1)
    #expect(runs.first?.id == run.id)
}

@Test
func fileStoreStartupWithMissingFileIsEmpty() async throws {
    let url = jsonFileURL()
    defer { try? FileManager.default.removeItem(at: url) }
    let store = try JSONFileResultsStore(url: url)
    let runs = try await store.listRuns()
    #expect(runs.isEmpty)
}
