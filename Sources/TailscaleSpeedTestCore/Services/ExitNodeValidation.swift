import Foundation

#if canImport(Darwin)
    import Darwin
#elseif canImport(Glibc)
    import Glibc
#endif

public enum ExitNodeValidationError: Error, Equatable, Sendable {
    case emptyDisplayName
    case emptyIdentifier
    case invalidIP(String)
    case duplicateIdentifier
}

extension ExitNodeValidationError: LocalizedError {
    public var errorDescription: String? {
        switch self {
        case .emptyDisplayName:
            "Display name cannot be empty."
        case .emptyIdentifier:
            "Exit node identifier cannot be empty."
        case let .invalidIP(ip):
            "Invalid IP address: \(ip)"
        case .duplicateIdentifier:
            "An exit node with this identifier already exists."
        }
    }
}

public struct ExitNodeValidation: Sendable {
    public init() {}

    public func validateForSave(_ node: ExitNode, in repository: ExitNodeRepository) async throws {
        try validateNodeFields(node)
        if try await repository.node(id: node.id) != nil {
            throw ExitNodeValidationError.duplicateIdentifier
        }
    }

    public func validateForUpdate(_ node: ExitNode, in _: ExitNodeRepository) async throws {
        try validateNodeFields(node)
    }

    public func validateNodeFields(_ node: ExitNode) throws {
        let trimmedName = node.displayName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else {
            throw ExitNodeValidationError.emptyDisplayName
        }
        guard !node.id.rawValue.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw ExitNodeValidationError.emptyIdentifier
        }
        if let ip = node.tailscaleIP {
            guard isValidTailscaleIP(ip) else {
                throw ExitNodeValidationError.invalidIP(ip)
            }
        }
    }

    public func isValidTailscaleIP(_ ip: String) -> Bool {
        guard !ip.isEmpty, ip == ip.trimmingCharacters(in: .whitespacesAndNewlines) else {
            return false
        }
        var ipv4 = in_addr()
        if ip.withCString({ inet_pton(AF_INET, $0, &ipv4) }) == 1 {
            return true
        }
        var ipv6 = in6_addr()
        if ip.withCString({ inet_pton(AF_INET6, $0, &ipv6) }) == 1 {
            return true
        }
        return false
    }
}
