import Foundation
@testable import TailscaleSpeedTestCore
import Testing

@Test
func exitNodeCodableRoundTripPreservesFields() throws {
    let now = Date(timeIntervalSince1970: 1_717_171_717)
    let node = ExitNode(
        id: ExitNodeIdentifier(rawValue: "node-1"),
        displayName: "Tokyo Exit",
        tailscaleDeviceName: "tokyo-exit",
        tailscaleIP: "100.64.0.1",
        region: "JP",
        note: "manual",
        source: .manual,
        capability: ExitNodeCapability(isExitNode: true),
        createdAt: now,
        updatedAt: now
    )
    let data = try JSONEncoder().encode(node)
    let decoded = try JSONDecoder().decode(ExitNode.self, from: data)
    #expect(decoded == node)
}

@Test
func exitNodeEqualityById() {
    let now = Date(timeIntervalSince1970: 1_717_171_717)
    let node1 = ExitNode(
        id: ExitNodeIdentifier(rawValue: "node-1"),
        displayName: "Tokyo Exit",
        source: .manual,
        createdAt: now,
        updatedAt: now
    )
    let node2 = ExitNode(
        id: ExitNodeIdentifier(rawValue: "node-1"),
        displayName: "Tokyo Exit",
        source: .manual,
        createdAt: now,
        updatedAt: now
    )
    #expect(node1 == node2)
}

@Test
func exitNodeInequalityByDifferentId() {
    let now = Date(timeIntervalSince1970: 1_717_171_717)
    let node1 = ExitNode(
        id: ExitNodeIdentifier(rawValue: "node-1"),
        displayName: "Tokyo Exit",
        source: .manual,
        createdAt: now,
        updatedAt: now
    )
    let node2 = ExitNode(
        id: ExitNodeIdentifier(rawValue: "node-2"),
        displayName: "London Exit",
        source: .manual,
        createdAt: now,
        updatedAt: now
    )
    #expect(node1 != node2)
}

@Test
func exitNodeOrderingByDisplayName() {
    let now = Date(timeIntervalSince1970: 1_717_171_717)
    let nodeA = ExitNode(
        id: ExitNodeIdentifier(rawValue: "3"),
        displayName: "Charlie",
        source: .manual,
        createdAt: now,
        updatedAt: now
    )
    let nodeB = ExitNode(
        id: ExitNodeIdentifier(rawValue: "1"),
        displayName: "Alpha",
        source: .manual,
        createdAt: now,
        updatedAt: now
    )
    let nodeC = ExitNode(
        id: ExitNodeIdentifier(rawValue: "2"),
        displayName: "Bravo",
        source: .manual,
        createdAt: now,
        updatedAt: now
    )
    let sorted = [nodeA, nodeB, nodeC].sorted()
    #expect(sorted.map(\.displayName) == ["Alpha", "Bravo", "Charlie"])
}

@Test
func exitNodeDefaultCapabilityDefaultsToFalse() {
    let now = Date(timeIntervalSince1970: 1_717_171_717)
    let node = ExitNode(
        id: ExitNodeIdentifier(rawValue: "n1"),
        displayName: "Test",
        source: .manual,
        createdAt: now,
        updatedAt: now
    )
    #expect(node.capability.isExitNode == false)
    #expect(node.capability.isSubnetRouter == false)
}

@Test
func exitNodeWithMinimalOptionalMetadata() {
    let now = Date(timeIntervalSince1970: 1_717_171_717)
    let node = ExitNode(
        id: ExitNodeIdentifier(rawValue: "minimal"),
        displayName: "Minimal",
        source: .manual,
        createdAt: now,
        updatedAt: now
    )
    #expect(node.tailscaleDeviceName == nil)
    #expect(node.tailscaleIP == nil)
    #expect(node.region == nil)
    #expect(node.note == nil)
}

@Test
func exitNodeIdentifierRawRepresentable() {
    let id = ExitNodeIdentifier(rawValue: "test-node")
    #expect(id.rawValue == "test-node")
}

@Test
func exitNodeIdentifierComparable() {
    let idA = ExitNodeIdentifier(rawValue: "alpha")
    let idB = ExitNodeIdentifier(rawValue: "bravo")
    #expect(idA < idB)
    #expect(idB > idA)
}

@Test
func exitNodeIdentifierCodableRoundTrip() throws {
    let original = ExitNodeIdentifier(rawValue: "node-42")
    let data = try JSONEncoder().encode(original)
    let decoded = try JSONDecoder().decode(ExitNodeIdentifier.self, from: data)
    #expect(decoded == original)
}

@Test
func exitNodeSourceManualCodable() throws {
    let source = ExitNodeSource.manual
    let data = try JSONEncoder().encode(source)
    let decoded = try JSONDecoder().decode(ExitNodeSource.self, from: data)
    #expect(decoded == source)
}

@Test
func exitNodeSourceImportedCodable() throws {
    let source = ExitNodeSource.imported(provider: "tailscale")
    let data = try JSONEncoder().encode(source)
    let decoded = try JSONDecoder().decode(ExitNodeSource.self, from: data)
    #expect(decoded == source)
}

@Test
func exitNodeCapabilityDefaultValues() {
    let cap = ExitNodeCapability()
    #expect(cap.isExitNode == false)
    #expect(cap.isSubnetRouter == false)
}

@Test
func exitNodeCapabilityCustomValues() {
    let cap = ExitNodeCapability(isExitNode: true, isSubnetRouter: false)
    #expect(cap.isExitNode == true)
    #expect(cap.isSubnetRouter == false)
}

@Test
func exitNodeCapabilityCodableRoundTrip() throws {
    let cap = ExitNodeCapability(isExitNode: true, isSubnetRouter: false)
    let data = try JSONEncoder().encode(cap)
    let decoded = try JSONDecoder().decode(ExitNodeCapability.self, from: data)
    #expect(decoded == cap)
}
