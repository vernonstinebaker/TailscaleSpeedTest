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
func resolveExcludesNodeWithMatchingTailscaleIP() throws {
    let resolver = BenchmarkTargetResolver()
    let strategy = BenchmarkConfiguration.TargetStrategy.fixed(identifier: "https://100.64.0.1")
    let node = ExitNode(
        id: ExitNodeIdentifier(rawValue: "exit-node-1"),
        displayName: "exit-node-1",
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
        id: ExitNodeIdentifier(rawValue: "exit-node-1"),
        displayName: "exit-node-1",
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
        id: ExitNodeIdentifier(rawValue: "exit-node-1"),
        displayName: "exit-node-1",
        tailscaleIP: nil,
        source: .imported(provider: "tailscale-api"),
        createdAt: Date(timeIntervalSince1970: 100),
        updatedAt: Date(timeIntervalSince1970: 100)
    )
    let target = try resolver.resolve(strategy, excluding: node)
    #expect(target.url.absoluteString == "https://benchmark.example.com")
}

@Test
func resolveExcludesNodeWithIPContainedInHost() throws {
    let resolver = BenchmarkTargetResolver()
    let strategy = BenchmarkConfiguration.TargetStrategy.fixed(identifier: "https://100.64.0.1:9387")
    let node = ExitNode(
        id: ExitNodeIdentifier(rawValue: "exit-node-1"),
        displayName: "exit-node-1",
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
func resolvePassesWithoutExclusionCheck() throws {
    let resolver = BenchmarkTargetResolver()
    let strategy = BenchmarkConfiguration.TargetStrategy.fixed(identifier: "https://benchmark.example.com")
    let target = try resolver.resolve(strategy, excluding: nil)
    #expect(target.url.absoluteString == "https://benchmark.example.com")
}
