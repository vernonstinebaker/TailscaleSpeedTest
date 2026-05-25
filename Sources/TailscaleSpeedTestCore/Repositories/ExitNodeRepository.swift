import Foundation

public enum ExitNodeRepositoryError: Error, Equatable, Sendable {
    case duplicateNode
    case nodeNotFound
}

public protocol ExitNodeRepository: Sendable {
    func listNodes() async throws -> [ExitNode]
    func node(id: ExitNodeIdentifier) async throws -> ExitNode?
    func saveNode(_ node: ExitNode) async throws
    func updateNode(_ node: ExitNode) async throws
    func deleteNode(id: ExitNodeIdentifier) async throws
}
