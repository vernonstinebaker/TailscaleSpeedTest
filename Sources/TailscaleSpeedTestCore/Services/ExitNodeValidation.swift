import Foundation

public enum ExitNodeValidationError: Error, Equatable, Sendable {
    case emptyDisplayName
    case emptyIdentifier
    case invalidIP(String)
    case duplicateIdentifier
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
        let tailscaleIPv4 = try? NSRegularExpression(pattern: #"^100\.\d{1,3}\.\d{1,3}\.\d{1,3}$"#)
        let ipv6 = try? NSRegularExpression(pattern: #"^fd7a:[\da-fA-F:]+$"#)
        let genericIPv4 = try? NSRegularExpression(pattern: #"^\d{1,3}\.\d{1,3}\.\d{1,3}\.\d{1,3}$"#)

        let range = NSRange(location: 0, length: ip.utf16.count)
        return tailscaleIPv4?.firstMatch(in: ip, range: range) != nil
            || ipv6?.firstMatch(in: ip, range: range) != nil
            || genericIPv4?.firstMatch(in: ip, range: range) != nil
    }
}
