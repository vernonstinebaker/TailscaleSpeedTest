import Foundation
@testable import TailscaleSpeedTestCore
import Testing

@Test
func resolveFixedTargetReturnsCorrectURL() throws {
    let resolver = BenchmarkTargetResolver()
    let strategy = BenchmarkConfiguration.TargetStrategy.fixed(identifier: "https://benchmark.example.com")
    let target = try resolver.resolve(strategy)
    #expect(target.url.absoluteString == "https://benchmark.example.com")
    #expect(target.identifier == "https://benchmark.example.com")
}

@Test
func resolveDynamicTargetThrows() {
    let resolver = BenchmarkTargetResolver()
    let strategy = BenchmarkConfiguration.TargetStrategy.dynamic
    #expect(throws: BenchmarkTargetResolverError.dynamicNotSupported) {
        try resolver.resolve(strategy)
    }
}

@Test
func resolveExcludesNodeWithMatchingTailscaleIP() {
    let resolver = BenchmarkTargetResolver()
    let strategy = BenchmarkConfiguration.TargetStrategy.fixed(identifier: "https://100.64.0.1")
    let node = ExitNode(
        id: ExitNodeIdentifier(rawValue: "exit-node-a"),
        displayName: "exit-node-a",
        tailscaleIP: "100.64.0.1",
        source: .imported(provider: "tailscale-api"),
        createdAt: Date(timeIntervalSince1970: 100),
        updatedAt: Date(timeIntervalSince1970: 100)
    )
    #expect(throws: BenchmarkTargetResolverError.nodeIsBenchmarkHost(node.id)) {
        try resolver.resolve(strategy, excluding: node)
    }
}

@Test
func resolveAllowsNodeWithDifferentIP() throws {
    let resolver = BenchmarkTargetResolver()
    let strategy = BenchmarkConfiguration.TargetStrategy.fixed(identifier: "https://benchmark.example.com")
    let node = ExitNode(
        id: ExitNodeIdentifier(rawValue: "exit-node-a"),
        displayName: "exit-node-a",
        tailscaleIP: "100.64.0.1",
        source: .imported(provider: "tailscale-api"),
        createdAt: Date(timeIntervalSince1970: 100),
        updatedAt: Date(timeIntervalSince1970: 100)
    )
    let target = try resolver.resolve(strategy, excluding: node)
    #expect(target.url.absoluteString == "https://benchmark.example.com")
}

@Test
func resolveAllowsNodeWithNoIP() throws {
    let resolver = BenchmarkTargetResolver()
    let strategy = BenchmarkConfiguration.TargetStrategy.fixed(identifier: "https://benchmark.example.com")
    let node = ExitNode(
        id: ExitNodeIdentifier(rawValue: "exit-node-a"),
        displayName: "exit-node-a",
        tailscaleIP: nil,
        source: .imported(provider: "tailscale-api"),
        createdAt: Date(timeIntervalSince1970: 100),
        updatedAt: Date(timeIntervalSince1970: 100)
    )
    let target = try resolver.resolve(strategy, excluding: node)
    #expect(target.url.absoluteString == "https://benchmark.example.com")
}

@Test
func resolveExcludesNodeMatchingHostWithPort() {
    let resolver = BenchmarkTargetResolver()
    let strategy = BenchmarkConfiguration.TargetStrategy.fixed(identifier: "https://100.64.0.1:9387")
    let node = ExitNode(
        id: ExitNodeIdentifier(rawValue: "exit-node-a"),
        displayName: "exit-node-a",
        tailscaleIP: "100.64.0.1",
        source: .imported(provider: "tailscale-api"),
        createdAt: Date(timeIntervalSince1970: 100),
        updatedAt: Date(timeIntervalSince1970: 100)
    )
    #expect(throws: BenchmarkTargetResolverError.nodeIsBenchmarkHost(node.id)) {
        try resolver.resolve(strategy, excluding: node)
    }
}

@Test
func resolveDoesNotFalselyExcludeIPPrefixMatch() throws {
    let resolver = BenchmarkTargetResolver()
    let strategy = BenchmarkConfiguration.TargetStrategy.fixed(identifier: "https://100.64.0.10:9387")
    let node = ExitNode(
        id: ExitNodeIdentifier(rawValue: "exit-node-b"),
        displayName: "exit-node-b",
        tailscaleIP: "100.64.0.1",
        source: .imported(provider: "tailscale-api"),
        createdAt: Date(timeIntervalSince1970: 100),
        updatedAt: Date(timeIntervalSince1970: 100)
    )
    let target = try resolver.resolve(strategy, excluding: node)
    #expect(target.url.host() == "100.64.0.10")
}

@Test
func resolvePassesWithoutExclusionCheck() throws {
    let resolver = BenchmarkTargetResolver()
    let strategy = BenchmarkConfiguration.TargetStrategy.fixed(identifier: "https://benchmark.example.com")
    let target = try resolver.resolve(strategy, excluding: nil)
    #expect(target.url.absoluteString == "https://benchmark.example.com")
}
