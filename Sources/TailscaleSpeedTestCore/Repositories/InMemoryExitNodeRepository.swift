import Foundation

public final actor InMemoryExitNodeRepository: ExitNodeRepository {
    private var nodes: [ExitNodeIdentifier: ExitNode] = [:]

    public init(initialNodes: [ExitNode] = []) {
        for node in initialNodes {
            nodes[node.id] = node
        }
    }

    public func listNodes() async throws -> [ExitNode] {
        nodes.values.sorted()
    }

    public func node(id: ExitNodeIdentifier) async throws -> ExitNode? {
        nodes[id]
    }

    public func saveNode(_ node: ExitNode) async throws {
        guard nodes[node.id] == nil else {
            throw ExitNodeRepositoryError.duplicateNode
        }
        nodes[node.id] = node
    }

    public func updateNode(_ node: ExitNode) async throws {
        guard nodes[node.id] != nil else {
            throw ExitNodeRepositoryError.nodeNotFound
        }
        nodes[node.id] = node
    }

    public func deleteNode(id: ExitNodeIdentifier) async throws {
        nodes[id] = nil
    }
}
