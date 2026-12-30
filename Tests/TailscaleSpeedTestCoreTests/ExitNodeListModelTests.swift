import Foundation
@testable import TailscaleSpeedTestCore
import Testing

struct StubTokenProvider: TailscaleTokenProvider {
    let token: String
    func accessToken() async throws -> String {
        token
    }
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
func listModelImportFromAPIWithoutServiceSetsError() async {
    let repo = InMemoryExitNodeRepository()
    let model = ExitNodeListModel(repository: repo)

    await model.importFromAPI()
    #expect(model.error != nil)
    #expect(model.isLoading == false)
}

@MainActor
@Test
func listModelImportPopulatesNodes() async {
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
        )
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
    #expect(model.importResultMessage == "Imported 2 devices")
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
    #expect(model.importResultMessage == "No devices found in tailnet")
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

@MainActor
@Test
func listModelPassesConfiguredTailnetAndSupportsManualCRUD() async throws {
    actor CapturingClient: TailscaleAPIClient {
        private(set) var capturedTailnet: String?

        func fetchDevices(tailnet: String, apiKey _: String) async throws -> [TailscaleDeviceDTO] {
            capturedTailnet = tailnet
            return []
        }
    }

    let repo = InMemoryExitNodeRepository()
    let client = CapturingClient()
    let model = ExitNodeListModel(
        repository: repo,
        importService: ExitNodeImportService(),
        apiClient: client,
        tokenProvider: StubTokenProvider(token: "test-key"),
        tailnet: "example.ts.net"
    )

    await model.importFromAPI()
    #expect(await client.capturedTailnet == "example.ts.net")

    let manual = ExitNode(
        id: ExitNodeIdentifier(rawValue: "manual-east"),
        displayName: "East Exit",
        tailscaleIP: "100.64.0.10",
        source: .manual,
        createdAt: Date(timeIntervalSince1970: 100),
        updatedAt: Date(timeIntervalSince1970: 100)
    )
    try await model.addManualNode(manual)
    #expect(model.nodes.count == 1)

    var edited = manual
    edited.displayName = "East Exit Renamed"
    try await model.updateManualNode(edited)
    #expect(model.nodes.first?.displayName == "East Exit Renamed")

    await model.deleteNode(id: manual.id)
    #expect(model.nodes.isEmpty)
}
