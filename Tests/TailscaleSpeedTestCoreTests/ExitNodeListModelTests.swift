import Foundation
@testable import TailscaleSpeedTestCore
import Testing

struct StubTokenProvider: TailscaleTokenProvider {
    let token: String
    func accessToken() async throws -> String { token }
}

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

@MainActor
@Test
func listModelImportPopulatesNodes() async throws {
    let repo = InMemoryExitNodeRepository()
    let devices = [
        TailscaleDeviceDTO(
            id: "1", nodeId: "n1", hostname: "exit1",
            tags: ["tag:exit-node"],
            advertisedRoutes: ["0.0.0.0/0"],
            enabledRoutes: ["0.0.0.0/0"]
        ),
        TailscaleDeviceDTO(
            id: "2", nodeId: "n2", hostname: "exit2",
            tags: ["tag:exit-node"],
            advertisedRoutes: ["0.0.0.0/0"],
            enabledRoutes: ["0.0.0.0/0"]
        ),
    ]
    let client = StubTailscaleAPIClient(result: .success(devices))
    let importService = ExitNodeImportService()
    let tokenProvider = StubTokenProvider(token: "test-key")
    let model = ExitNodeListModel(
        repository: repo,
        importService: importService,
        apiClient: client,
        tokenProvider: tokenProvider,
        tailnet: "test.ts.net"
    )

    await model.importFromAPI()
    #expect(model.nodes.count == 2)
    #expect(model.error == nil)
    #expect(model.importResultMessage == "Imported 2 nodes")
}

@MainActor
@Test
func listModelImportShowsNoNodesMessage() async {
    let repo = InMemoryExitNodeRepository()
    let client = StubTailscaleAPIClient(result: .success([]))
    let importService = ExitNodeImportService()
    let tokenProvider = StubTokenProvider(token: "test-key")
    let model = ExitNodeListModel(
        repository: repo,
        importService: importService,
        apiClient: client,
        tokenProvider: tokenProvider,
        tailnet: "test.ts.net"
    )

    await model.importFromAPI()
    #expect(model.nodes.isEmpty)
    #expect(model.importResultMessage == "No exit nodes found in tailnet")
}

@MainActor
@Test
func listModelImportSetsErrorOnFailure() async {
    let repo = InMemoryExitNodeRepository()
    let client = StubTailscaleAPIClient(result: .failure(TailscaleAPIError.unauthorized))
    let importService = ExitNodeImportService()
    let tokenProvider = StubTokenProvider(token: "bad-key")
    let model = ExitNodeListModel(
        repository: repo,
        importService: importService,
        apiClient: client,
        tokenProvider: tokenProvider,
        tailnet: "test.ts.net"
    )

    await model.importFromAPI()
    #expect(model.nodes.isEmpty)
    #expect(model.error != nil)
}
