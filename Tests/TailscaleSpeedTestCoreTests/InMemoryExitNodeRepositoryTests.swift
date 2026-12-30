import Foundation
@testable import TailscaleSpeedTestCore
import Testing

@Test
func emptyListReturnsNoNodes() async throws {
    let repo = InMemoryExitNodeRepository()
    let nodes = try await repo.listNodes()
    #expect(nodes.isEmpty)
}

@Test
func saveAndListNode() async throws {
    let repo = InMemoryExitNodeRepository()
    let node = ExitNode(
        id: ExitNodeIdentifier(rawValue: "n1"),
        displayName: "Node 1",
        source: .manual,
        createdAt: Date(timeIntervalSince1970: 100),
        updatedAt: Date(timeIntervalSince1970: 100)
    )
    try await repo.saveNode(node)
    let nodes = try await repo.listNodes()
    #expect(nodes.count == 1)
    #expect(nodes.first == node)
}

@Test
func saveMultipleNodes() async throws {
    let repo = InMemoryExitNodeRepository()
    let node1 = ExitNode(
        id: ExitNodeIdentifier(rawValue: "n1"),
        displayName: "Alpha",
        source: .manual,
        createdAt: Date(timeIntervalSince1970: 100),
        updatedAt: Date(timeIntervalSince1970: 100)
    )
    let node2 = ExitNode(
        id: ExitNodeIdentifier(rawValue: "n2"),
        displayName: "Bravo",
        source: .manual,
        createdAt: Date(timeIntervalSince1970: 100),
        updatedAt: Date(timeIntervalSince1970: 100)
    )
    try await repo.saveNode(node1)
    try await repo.saveNode(node2)
    let nodes = try await repo.listNodes()
    #expect(nodes.count == 2)
}

@Test
func getNodeById() async throws {
    let repo = InMemoryExitNodeRepository()
    let node = ExitNode(
        id: ExitNodeIdentifier(rawValue: "n1"),
        displayName: "Node 1",
        source: .manual,
        createdAt: Date(timeIntervalSince1970: 100),
        updatedAt: Date(timeIntervalSince1970: 100)
    )
    try await repo.saveNode(node)
    let fetched = try await repo.node(id: ExitNodeIdentifier(rawValue: "n1"))
    #expect(fetched == node)
}

@Test
func getNodeByIdNotFound() async throws {
    let repo = InMemoryExitNodeRepository()
    let fetched = try await repo.node(id: ExitNodeIdentifier(rawValue: "nonexistent"))
    #expect(fetched == nil)
}

@Test
func updateNodeModifiesFields() async throws {
    let repo = InMemoryExitNodeRepository()
    let node = ExitNode(
        id: ExitNodeIdentifier(rawValue: "n1"),
        displayName: "Old Name",
        source: .manual,
        createdAt: Date(timeIntervalSince1970: 100),
        updatedAt: Date(timeIntervalSince1970: 100)
    )
    try await repo.saveNode(node)
    let updated = ExitNode(
        id: ExitNodeIdentifier(rawValue: "n1"),
        displayName: "New Name",
        source: .manual,
        createdAt: Date(timeIntervalSince1970: 100),
        updatedAt: Date(timeIntervalSince1970: 200)
    )
    try await repo.updateNode(updated)
    let fetched = try await repo.node(id: ExitNodeIdentifier(rawValue: "n1"))
    #expect(fetched?.displayName == "New Name")
    #expect(fetched?.updatedAt == Date(timeIntervalSince1970: 200))
}

@Test
func updateNodeNotFoundThrows() async throws {
    let repo = InMemoryExitNodeRepository()
    let node = ExitNode(
        id: ExitNodeIdentifier(rawValue: "n1"),
        displayName: "Lost",
        source: .manual,
        createdAt: Date(timeIntervalSince1970: 100),
        updatedAt: Date(timeIntervalSince1970: 100)
    )
    do {
        try await repo.updateNode(node)
        Issue.record("Expected error")
    } catch {
        #expect((error as? ExitNodeRepositoryError) == .nodeNotFound)
    }
}

@Test
func deleteNodeRemovesFromList() async throws {
    let repo = InMemoryExitNodeRepository()
    let node = ExitNode(
        id: ExitNodeIdentifier(rawValue: "n1"),
        displayName: "Node 1",
        source: .manual,
        createdAt: Date(timeIntervalSince1970: 100),
        updatedAt: Date(timeIntervalSince1970: 100)
    )
    try await repo.saveNode(node)
    try await repo.deleteNode(id: ExitNodeIdentifier(rawValue: "n1"))
    let nodes = try await repo.listNodes()
    #expect(nodes.isEmpty)
}

@Test
func deleteNonexistentNodeDoesNotThrow() async throws {
    let repo = InMemoryExitNodeRepository()
    try await repo.deleteNode(id: ExitNodeIdentifier(rawValue: "ghost"))
    // Should not throw
}

@Test
func saveDuplicateNodeIdentifierThrows() async throws {
    let repo = InMemoryExitNodeRepository()
    let node = ExitNode(
        id: ExitNodeIdentifier(rawValue: "n1"),
        displayName: "First",
        source: .manual,
        createdAt: Date(timeIntervalSince1970: 100),
        updatedAt: Date(timeIntervalSince1970: 100)
    )
    try await repo.saveNode(node)
    let duplicate = ExitNode(
        id: ExitNodeIdentifier(rawValue: "n1"),
        displayName: "Second",
        source: .manual,
        createdAt: Date(timeIntervalSince1970: 100),
        updatedAt: Date(timeIntervalSince1970: 100)
    )
    do {
        try await repo.saveNode(duplicate)
        Issue.record("Expected duplicate error")
    } catch {
        #expect((error as? ExitNodeRepositoryError) == .duplicateNode)
    }
}

@Test
func listNodesReturnsSortedByName() async throws {
    let repo = InMemoryExitNodeRepository()
    let node1 = ExitNode(
        id: ExitNodeIdentifier(rawValue: "n3"),
        displayName: "Charlie",
        source: .manual,
        createdAt: Date(timeIntervalSince1970: 100),
        updatedAt: Date(timeIntervalSince1970: 100)
    )
    let node2 = ExitNode(
        id: ExitNodeIdentifier(rawValue: "n1"),
        displayName: "Alpha",
        source: .manual,
        createdAt: Date(timeIntervalSince1970: 100),
        updatedAt: Date(timeIntervalSince1970: 100)
    )
    let node3 = ExitNode(
        id: ExitNodeIdentifier(rawValue: "n2"),
        displayName: "Bravo",
        source: .manual,
        createdAt: Date(timeIntervalSince1970: 100),
        updatedAt: Date(timeIntervalSince1970: 100)
    )
    try await repo.saveNode(node1)
    try await repo.saveNode(node2)
    try await repo.saveNode(node3)
    let nodes = try await repo.listNodes()
    #expect(nodes.map(\.displayName) == ["Alpha", "Bravo", "Charlie"])
}
