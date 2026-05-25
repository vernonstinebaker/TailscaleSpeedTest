import Foundation

public enum BenchmarkTargetResolverError: Error, Sendable, Equatable {
    case dynamicNotSupported
    case nodeIsBenchmarkHost(ExitNodeIdentifier)
}

public struct BenchmarkTargetResolver: Sendable {
    public init() {}

    public func resolve(
        _ strategy: BenchmarkConfiguration.TargetStrategy,
        excluding node: ExitNode? = nil
    ) throws -> BenchmarkTarget {
        let target: BenchmarkTarget
        switch strategy {
        case let .fixed(identifier):
            guard let url = URL(string: identifier) else {
                throw BenchmarkTargetResolverError.dynamicNotSupported
            }
            target = BenchmarkTarget(url: url, identifier: identifier)
        case .dynamic:
            throw BenchmarkTargetResolverError.dynamicNotSupported
        }

        if let node, let ip = node.tailscaleIP, let host = target.url.host {
            if ip == host || host.contains(ip) {
                throw BenchmarkTargetResolverError.nodeIsBenchmarkHost(node.id)
            }
        }

        return target
    }
}
