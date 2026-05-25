import Foundation

public protocol AutomationStatusProvider: Sendable {
    func isTailscaleConnected() async throws -> Bool
    func activeExitNodeIdentifier() async throws -> String?
}
