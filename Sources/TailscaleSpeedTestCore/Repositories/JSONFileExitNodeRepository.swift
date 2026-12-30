import Foundation
import OSLog

public final actor JSONFileExitNodeRepository: ExitNodeRepository {
    private var nodes: [ExitNodeIdentifier: ExitNode] = [:]
    private let url: URL
    private let encoder: JSONEncoder
    private let decoder: JSONDecoder
    private let logger: Logger

    public init(url: URL) throws {
        self.url = url
        encoder = JSONEncoder()
        decoder = JSONDecoder()
        logger = Logger(subsystem: "com.tailscale-speed-test", category: "json-file-exit-node-repo")
        if FileManager.default.fileExists(atPath: url.path) {
            do {
                let data = try Data(contentsOf: url)
                let items = try decoder.decode([ExitNode].self, from: data)
                for node in items {
                    nodes[node.id] = node
                }
            } catch {
                logger
                    .warning(
                        "Failed to decode exit nodes from \(url.lastPathComponent): \(error.localizedDescription). Starting empty."
                    )
            }
        }
    }

    private func save() throws {
        let items = Array(nodes.values)
        let data = try encoder.encode(items)
        try data.write(to: url, options: .atomic)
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
        try save()
    }

    public func updateNode(_ node: ExitNode) async throws {
        guard nodes[node.id] != nil else {
            throw ExitNodeRepositoryError.nodeNotFound
        }
        nodes[node.id] = node
        try save()
    }

    public func deleteNode(id: ExitNodeIdentifier) async throws {
        nodes[id] = nil
        try save()
    }
}
