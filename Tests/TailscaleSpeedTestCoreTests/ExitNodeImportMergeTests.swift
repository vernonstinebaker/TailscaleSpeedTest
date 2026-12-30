import Foundation
@testable import TailscaleSpeedTestCore
import Testing

@Test
func importAndMergePreservesManualNodesAndOverridesOnIDCollision() async throws {
    let repo = InMemoryExitNodeRepository()
    let manualOnly = ExitNode(
        id: ExitNodeIdentifier(rawValue: "manual-1"),
        displayName: "Manual Only",
        tailscaleIP: "100.64.0.99",
        source: .manual,
        createdAt: Date(timeIntervalSince1970: 100),
        updatedAt: Date(timeIntervalSince1970: 100)
    )
    let manualOverride = ExitNode(
        id: ExitNodeIdentifier(rawValue: "nCollision"),
        displayName: "My Custom Label",
        tailscaleIP: "100.64.0.42",
        note: "keep this override",
        source: .manual,
        createdAt: Date(timeIntervalSince1970: 100),
        updatedAt: Date(timeIntervalSince1970: 100)
    )
    let staleImported = ExitNode(
        id: ExitNodeIdentifier(rawValue: "nStale"),
        displayName: "Stale Imported",
        source: .imported(provider: "tailscale"),
        createdAt: Date(timeIntervalSince1970: 100),
        updatedAt: Date(timeIntervalSince1970: 100)
    )
    try await repo.saveNode(manualOnly)
    try await repo.saveNode(manualOverride)
    try await repo.saveNode(staleImported)

    let dtos = [
        TailscaleDeviceDTO(
            id: "1",
            nodeId: "nCollision",
            hostname: "api-hostname",
            tags: ["tag:exit-node"],
            advertisedRoutes: ["0.0.0.0/0"],
            enabledRoutes: ["0.0.0.0/0"]
        ),
        TailscaleDeviceDTO(
            id: "2",
            nodeId: "nFresh",
            hostname: "fresh-exit",
            tags: ["tag:exit-node"],
            advertisedRoutes: ["0.0.0.0/0"],
            enabledRoutes: ["0.0.0.0/0"]
        )
    ]

    try await ExitNodeImportService().importAndMerge(dtos, routes: [:], into: repo)

    let nodes = try await repo.listNodes()
    #expect(nodes.map(\.id.rawValue).sorted() == ["manual-1", "nCollision", "nFresh"])
    #expect(try await repo.node(id: ExitNodeIdentifier(rawValue: "manual-1"))?.displayName == "Manual Only")
    #expect(try await repo.node(id: ExitNodeIdentifier(rawValue: "nCollision"))?.displayName == "My Custom Label")
    #expect(try await repo.node(id: ExitNodeIdentifier(rawValue: "nCollision"))?.source == .manual)
    #expect(try await repo.node(id: ExitNodeIdentifier(rawValue: "nStale")) == nil)
}
