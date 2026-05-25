import Foundation
@testable import TailscaleSpeedTestCore
import Testing

@MainActor
@Test
func listModelLoadsNodes() async throws {
    let repo = InMemoryExitNodeRepository()
    let model = ExitNodeListModel(repository: repo)

    let node = ExitNode(
        id: ExitNodeIdentifier(rawValue: "n1"),
        displayName: "Node 1",
        source: .manual,
        createdAt: Date(timeIntervalSince1970: 100),
        updatedAt: Date(timeIntervalSince1970: 100)
    )
    try await repo.saveNode(node)

    await model.loadNodes()
    #expect(model.nodes.count == 1)
    #expect(model.nodes[0].id.rawValue == "n1")
    #expect(model.isLoading == false)
    #expect(model.error == nil)
}

@MainActor
@Test
func listModelLoadsEmptyWhenNoNodes() async {
    let repo = InMemoryExitNodeRepository()
    let model = ExitNodeListModel(repository: repo)

    await model.loadNodes()
    #expect(model.nodes.isEmpty)
    #expect(model.isLoading == false)
}

@MainActor
@Test
func listModelDeletesNode() async throws {
    let repo = InMemoryExitNodeRepository()
    let model = ExitNodeListModel(repository: repo)

    let node = ExitNode(
        id: ExitNodeIdentifier(rawValue: "n1"),
        displayName: "Node 1",
        source: .manual,
        createdAt: Date(timeIntervalSince1970: 100),
        updatedAt: Date(timeIntervalSince1970: 100)
    )
    try await repo.saveNode(node)
    await model.loadNodes()
    #expect(model.nodes.count == 1)

    await model.deleteNode(id: node.id)
    #expect(model.nodes.isEmpty)
}

@MainActor
@Test
func listModelImportFromAPIWithoutServiceSetsError() async {
    let repo = InMemoryExitNodeRepository()
    let model = ExitNodeListModel(repository: repo)

    await model.importFromAPI()
    #expect(model.error != nil)
    #expect(model.isLoading == false)
}

@MainActor
@Test
func listModelSavesManualNode() async {
    let repo = InMemoryExitNodeRepository()
    let model = ExitNodeListModel(repository: repo)

    await model.saveManualNode(
        id: ExitNodeIdentifier(rawValue: "manual-1"),
        displayName: "My Manual Node",
        tailscaleIP: "100.64.0.1"
    )

    #expect(model.nodes.count == 1)
    #expect(model.nodes[0].displayName == "My Manual Node")
    #expect(model.nodes[0].source == .manual)
}
