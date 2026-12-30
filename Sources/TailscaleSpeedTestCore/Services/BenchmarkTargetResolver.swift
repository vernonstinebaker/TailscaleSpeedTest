import Foundation

public enum BenchmarkTargetResolverError: Error, Sendable, Equatable {
    case dynamicNotSupported
    case invalidTargetURL(String)
    case nodeIsBenchmarkHost(ExitNodeIdentifier)
}

extension BenchmarkTargetResolverError: LocalizedError {
    public var errorDescription: String? {
        switch self {
        case .dynamicNotSupported:
            "Dynamic benchmark targets are not yet supported."
        case let .invalidTargetURL(value):
            "Invalid benchmark target URL: \(value)"
        case let .nodeIsBenchmarkHost(nodeID):
            "Exit node \(nodeID.rawValue) hosts the selected benchmark target."
        }
    }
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
            guard
                let url = URL(string: identifier),
                let scheme = url.scheme?.lowercased(),
                scheme == "http" || scheme == "https",
                let host = url.host(),
                !host.isEmpty else
            {
                throw BenchmarkTargetResolverError.invalidTargetURL(identifier)
            }
            target = BenchmarkTarget(url: url, identifier: identifier)
        case .dynamic:
            throw BenchmarkTargetResolverError.dynamicNotSupported
        }

        if let node, Self.isNodeMatchingTargetHost(node, targetURL: target.url) {
            throw BenchmarkTargetResolverError.nodeIsBenchmarkHost(node.id)
        }

        return target
    }

    public static func isNodeMatchingTargetHost(_ node: ExitNode, targetURL: URL) -> Bool {
        guard let rawHost = targetURL.host()?.lowercased(), !rawHost.isEmpty else {
            return false
        }
        let host = rawHost.trimmingCharacters(in: CharacterSet(charactersIn: "[]"))

        if let ip = node.tailscaleIP?.lowercased(), !ip.isEmpty, ip == host {
            return true
        }
        if node.displayName.lowercased() == host {
            return true
        }
        if let deviceName = node.tailscaleDeviceName?.lowercased(), !deviceName.isEmpty, deviceName == host {
            return true
        }
        return false
    }
}
