import Foundation
@testable import TailscaleSpeedTestCore
import Testing

@Test
func importMapsDeviceToExitNode() throws {
    let dto = TailscaleDeviceDTO(
        id: "123",
        nodeId: "nTest01",
        name: "exit.test.ts.net",
        hostname: "exit",
        addresses: ["100.64.0.1"],
        tags: ["tag:exit-node"],
        os: "linux",
        advertisedRoutes: ["0.0.0.0/0"],
        enabledRoutes: ["0.0.0.0/0"],
        isExternal: false,
        authorized: true
    )
    let service = ExitNodeImportService()
    let nodes = service.mapDTOsToExitNodes([dto])
    #expect(nodes.count == 1)
    let node = try #require(nodes.first)
    #expect(node.id.rawValue == "nTest01")
    #expect(node.displayName == "exit")
    #expect(node.tailscaleDeviceName == "exit.test.ts.net")
    #expect(node.tailscaleIP == "100.64.0.1")
    #expect(node.source == .imported(provider: "tailscale"))
    #expect(node.capability.isExitNode == true)
}

@Test
func importIncludesSubnetRouterWithoutExitNodeTag() {
    let dto = TailscaleDeviceDTO(
        id: "123",
        nodeId: "nTest01",
        name: "server.test.ts.net",
        hostname: "server",
        tags: ["tag:ci"],
        advertisedRoutes: ["10.0.0.0/16"],
        enabledRoutes: ["10.0.0.0/16"],
        authorized: true
    )
    let service = ExitNodeImportService()
    let nodes = service.mapDTOsToExitNodes([dto])
    #expect(nodes.count == 1)
    #expect(nodes[0].capability.isExitNode == false)
    #expect(nodes[0].capability.isSubnetRouter == true)
}

@Test
func importSkipsDeviceWithoutAdvertisedExitRoute() {
    let dto = TailscaleDeviceDTO(
        id: "123",
        nodeId: "nTest01",
        name: "server.test.ts.net",
        hostname: "server",
        tags: ["tag:exit-node"],
        advertisedRoutes: ["10.0.0.0/16"],
        enabledRoutes: [],
        authorized: true
    )
    let service = ExitNodeImportService()
    let nodes = service.mapDTOsToExitNodes([dto])
    #expect(nodes.count == 1)
    #expect(nodes[0].capability.isExitNode == false)
    #expect(nodes[0].capability.isSubnetRouter == true)
}

@Test
func importFiltersMultipleDevices() {
    let dtos = [
        TailscaleDeviceDTO(id: "1", nodeId: "n1", name: "exit1.ts.net", hostname: "exit1",
                           tags: ["tag:exit-node"], advertisedRoutes: ["0.0.0.0/0"], enabledRoutes: ["0.0.0.0/0"]),
        TailscaleDeviceDTO(id: "2", nodeId: "n2", name: "server.ts.net", hostname: "server",
                           tags: ["tag:ci"], advertisedRoutes: ["10.0.0.0/16"], enabledRoutes: ["10.0.0.0/16"]),
        TailscaleDeviceDTO(id: "3", nodeId: "n3", name: "exit2.ts.net", hostname: "exit2",
                           tags: ["tag:exit-node"], advertisedRoutes: ["0.0.0.0/0"], enabledRoutes: ["0.0.0.0/0"]),
    ]
    let service = ExitNodeImportService()
    let nodes = service.mapDTOsToExitNodes(dtos)
    #expect(nodes.count == 3)
    #expect(nodes.map(\.id.rawValue).sorted() == ["n1", "n2", "n3"])
}

@Test
func importUsesIdAsFallbackWhenHostnameIsNil() throws {
    let dto = TailscaleDeviceDTO(
        id: "123",
        nodeId: "nTest01",
        name: "exit.test.ts.net",
        tags: ["tag:exit-node"],
        advertisedRoutes: ["0.0.0.0/0"],
        enabledRoutes: ["0.0.0.0/0"]
    )
    let service = ExitNodeImportService()
    let nodes = service.mapDTOsToExitNodes([dto])
    let node = try #require(nodes.first)
    #expect(node.displayName == "exit.test.ts.net")
}

@Test
func importUsesNodeIdWhenIdIsEmpty() throws {
    let dto = TailscaleDeviceDTO(
        id: "",
        nodeId: "nFallback01",
        tags: ["tag:exit-node"],
        advertisedRoutes: ["0.0.0.0/0"],
        enabledRoutes: ["0.0.0.0/0"]
    )
    let service = ExitNodeImportService()
    let nodes = service.mapDTOsToExitNodes([dto])
    let node = try #require(nodes.first)
    #expect(node.id.rawValue == "nFallback01")
    #expect(node.capability.isExitNode == true)
}

@Test
func importSetsCapabilityBasedOnEnabledExitRoute() throws {
    let dto = TailscaleDeviceDTO(
        id: "1",
        nodeId: "n1",
        hostname: "exit",
        tags: ["tag:exit-node"],
        advertisedRoutes: ["0.0.0.0/0", "::/0"],
        enabledRoutes: ["0.0.0.0/0"]
    )
    let service = ExitNodeImportService()
    let nodes = service.mapDTOsToExitNodes([dto])
    let node = try #require(nodes.first)
    #expect(node.capability.isExitNode == true)
}

@Test
func importDoesNotSetExitCapabilityWhenNotEnabled() throws {
    let dto = TailscaleDeviceDTO(
        id: "1",
        nodeId: "n1",
        hostname: "router",
        tags: ["tag:exit-node"],
        advertisedRoutes: ["0.0.0.0/0"],
        enabledRoutes: []
    )
    let service = ExitNodeImportService()
    let nodes = service.mapDTOsToExitNodes([dto])
    let node = try #require(nodes.first)
    #expect(node.capability.isExitNode == false)
}

@Test
func importMarksSubnetRouterCapability() throws {
    let dto = TailscaleDeviceDTO(
        id: "1",
        nodeId: "n1",
        hostname: "router",
        tags: ["tag:exit-node"],
        advertisedRoutes: ["0.0.0.0/0", "192.168.1.0/24"],
        enabledRoutes: ["0.0.0.0/0"]
    )
    let service = ExitNodeImportService()
    let nodes = service.mapDTOsToExitNodes([dto])
    let node = try #require(nodes.first)
    #expect(node.capability.isExitNode == true)
}

@Test
func importAndMergeWithExistingRepository() async throws {
    let repo = InMemoryExitNodeRepository()
    let existingNode = ExitNode(
        id: ExitNodeIdentifier(rawValue: "nExisting"),
        displayName: "My Manual Node",
        source: .manual,
        createdAt: Date(timeIntervalSince1970: 100),
        updatedAt: Date(timeIntervalSince1970: 100)
    )
    try await repo.saveNode(existingNode)

    let dtos = [
        TailscaleDeviceDTO(id: "1", nodeId: "nImported01", hostname: "imported-node",
                           tags: ["tag:exit-node"], advertisedRoutes: ["0.0.0.0/0"], enabledRoutes: ["0.0.0.0/0"]),
    ]
    let service = ExitNodeImportService()
    try await service.importAndMerge(dtos, routes: [:], into: repo)

    let allNodes = try await repo.listNodes()
    #expect(allNodes.count == 2)

    let manualNode = try await repo.node(id: ExitNodeIdentifier(rawValue: "nExisting"))
    #expect(manualNode?.displayName == "My Manual Node")
    #expect(manualNode?.source == .manual)

    let importedNode = try await repo.node(id: ExitNodeIdentifier(rawValue: "nImported01"))
    #expect(importedNode?.source == .imported(provider: "tailscale"))
}

@Test
func importReplacesPreviouslyImportedNodeWithSameId() async throws {
    let repo = InMemoryExitNodeRepository()
    let old = ExitNode(
        id: ExitNodeIdentifier(rawValue: "nImported01"),
        displayName: "old-name",
        source: .imported(provider: "tailscale"),
        createdAt: Date(timeIntervalSince1970: 100),
        updatedAt: Date(timeIntervalSince1970: 100)
    )
    try await repo.saveNode(old)

    let dtos = [
        TailscaleDeviceDTO(id: "1", nodeId: "nImported01", hostname: "new-name",
                           tags: ["tag:exit-node"], advertisedRoutes: ["0.0.0.0/0"], enabledRoutes: ["0.0.0.0/0"]),
    ]
    let service = ExitNodeImportService()
    try await service.importAndMerge(dtos, routes: [:], into: repo)
    let updated = try await repo.node(id: ExitNodeIdentifier(rawValue: "nImported01"))
    #expect(updated?.displayName == "new-name")
    #expect(updated?.source == .imported(provider: "tailscale"))
}

@Test
func importDoesNotOverwriteManualNodeWithSameId() async throws {
    let repo = InMemoryExitNodeRepository()
    let manual = ExitNode(
        id: ExitNodeIdentifier(rawValue: "nImported01"),
        displayName: "My Manual Override",
        source: .manual,
        createdAt: Date(timeIntervalSince1970: 100),
        updatedAt: Date(timeIntervalSince1970: 100)
    )
    try await repo.saveNode(manual)

    let dtos = [
        TailscaleDeviceDTO(id: "1", nodeId: "nImported01", hostname: "auto-name",
                           tags: ["tag:exit-node"], advertisedRoutes: ["0.0.0.0/0"], enabledRoutes: ["0.0.0.0/0"]),
    ]
    let service = ExitNodeImportService()
    try await service.importAndMerge(dtos, routes: [:], into: repo)
    let node = try await repo.node(id: ExitNodeIdentifier(rawValue: "nImported01"))
    #expect(node?.displayName == "My Manual Override")
    #expect(node?.source == .manual)
}

@Test
func importRemovesStaleImportedNodes() async throws {
    let repo = InMemoryExitNodeRepository()
    let stale = ExitNode(
        id: ExitNodeIdentifier(rawValue: "nStale"),
        displayName: "Stale",
        source: .imported(provider: "tailscale"),
        createdAt: Date(timeIntervalSince1970: 100),
        updatedAt: Date(timeIntervalSince1970: 100)
    )
    try await repo.saveNode(stale)

    let dtos: [TailscaleDeviceDTO] = []
    let service = ExitNodeImportService()
    try await service.importAndMerge(dtos, routes: [:], into: repo)
    let node = try await repo.node(id: ExitNodeIdentifier(rawValue: "nStale"))
    #expect(node == nil)
}

@Test
func importPreservesManualNodesWhenRemovingStaleImported() async throws {
    let repo = InMemoryExitNodeRepository()
    let manual = ExitNode(
        id: ExitNodeIdentifier(rawValue: "nManual"),
        displayName: "Keep Me",
        source: .manual,
        createdAt: Date(timeIntervalSince1970: 100),
        updatedAt: Date(timeIntervalSince1970: 100)
    )
    try await repo.saveNode(manual)
    let stale = ExitNode(
        id: ExitNodeIdentifier(rawValue: "nStale"),
        displayName: "Remove Me",
        source: .imported(provider: "tailscale"),
        createdAt: Date(timeIntervalSince1970: 100),
        updatedAt: Date(timeIntervalSince1970: 100)
    )
    try await repo.saveNode(stale)

    let dtos: [TailscaleDeviceDTO] = []
    let service = ExitNodeImportService()
    try await service.importAndMerge(dtos, routes: [:], into: repo)
    let nodes = try await repo.listNodes()
    #expect(nodes.count == 1)
    #expect(nodes.first?.id.rawValue == "nManual")
}

@Test
func importRoundTripEndToEnd() async throws {
    let repo = InMemoryExitNodeRepository()
    let dtos = [
        TailscaleDeviceDTO(id: "1", nodeId: "n1", hostname: "exit-one",
                           tags: ["tag:exit-node"], advertisedRoutes: ["0.0.0.0/0"], enabledRoutes: ["0.0.0.0/0"]),
        TailscaleDeviceDTO(id: "2", nodeId: "n2", hostname: "exit-two",
                           tags: ["tag:exit-node"], advertisedRoutes: ["0.0.0.0/0"], enabledRoutes: ["0.0.0.0/0"]),
    ]
    let client = StubTailscaleAPIClient(result: .success(dtos))
    let config = TailscaleAPIConfiguration(tailnet: "test.ts.net", apiKey: "tskey-test")
    let service = ExitNodeImportService()

    try await service.importFromAPI(client: client, config: config, into: repo)

    let nodes = try await repo.listNodes()
    #expect(nodes.count == 2)
    #expect(nodes.map(\.id.rawValue).sorted() == ["n1", "n2"])
}

@Test
func importFromAPIPropagatesErrors() async {
    let repo = InMemoryExitNodeRepository()
    let client = StubTailscaleAPIClient(result: .failure(TailscaleAPIError.unauthorized))
    let config = TailscaleAPIConfiguration(tailnet: "test.ts.net", apiKey: "bad")
    let service = ExitNodeImportService()

    do {
        try await service.importFromAPI(client: client, config: config, into: repo)
        Issue.record("Expected error")
    } catch {
        #expect((error as? TailscaleAPIError) == .unauthorized)
    }
}

@Test
func importCandidateFilteringEmptyList() {
    let service = ExitNodeImportService()
    let nodes = service.mapDTOsToExitNodes([])
    #expect(nodes.isEmpty)
}

@Test
func isExitNodeCandidateEnabledRoute() {
    let device = TailscaleDeviceDTO(id: "1", nodeId: "n1", hostname: "exit",
                                    tags: ["tag:exit-node"],
                                    advertisedRoutes: ["0.0.0.0/0"],
                                    enabledRoutes: ["0.0.0.0/0"])
    #expect(ExitNodeImportService.isExitNodeCandidate(device) == true)
}

@Test
func isExitNodeCandidateAdvertisedOnly() {
    let device = TailscaleDeviceDTO(id: "1", nodeId: "n1", hostname: "exit",
                                    tags: ["tag:exit-node"],
                                    advertisedRoutes: ["0.0.0.0/0"],
                                    enabledRoutes: [])
    #expect(ExitNodeImportService.isExitNodeCandidate(device) == true)
}

@Test
func isExitNodeCandidateNoRoutes() {
    let device = TailscaleDeviceDTO(id: "1", nodeId: "n1", hostname: "exit",
                                    tags: ["tag:exit-node"],
                                    advertisedRoutes: [],
                                    enabledRoutes: [])
    #expect(ExitNodeImportService.isExitNodeCandidate(device) == true)
}

@Test
func isExitNodeCandidateSubnetRouterOnly() {
    let device = TailscaleDeviceDTO(id: "1", nodeId: "n1", hostname: "router",
                                    tags: ["tag:exit-node"],
                                    advertisedRoutes: ["10.0.0.0/16"],
                                    enabledRoutes: ["10.0.0.0/16"])
    #expect(ExitNodeImportService.isExitNodeCandidate(device) == true)
}
