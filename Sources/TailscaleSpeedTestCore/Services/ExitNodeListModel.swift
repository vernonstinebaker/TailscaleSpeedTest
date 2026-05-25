import Foundation

@MainActor
@Observable
public class ExitNodeListModel {
    public var nodes: [ExitNode] = []
    public var isLoading = false
    public var error: String?

    private let repository: ExitNodeRepository
    private let importService: ExitNodeImportService?
    private let apiClient: TailscaleAPIClient?
    private let apiConfig: TailscaleAPIConfiguration?

    public init(
        repository: ExitNodeRepository,
        importService: ExitNodeImportService? = nil,
        apiClient: TailscaleAPIClient? = nil,
        apiConfig: TailscaleAPIConfiguration? = nil
    ) {
        self.repository = repository
        self.importService = importService
        self.apiClient = apiClient
        self.apiConfig = apiConfig
    }

    public func loadNodes() async {
        isLoading = true
        error = nil
        do {
            nodes = try await repository.listNodes()
        } catch {
            self.error = error.localizedDescription
        }
        isLoading = false
    }

    public func deleteNode(id: ExitNodeIdentifier) async {
        do {
            try await repository.deleteNode(id: id)
            nodes.removeAll { $0.id == id }
        } catch {
            self.error = error.localizedDescription
        }
    }

    public func importFromAPI() async {
        guard let importService, let apiClient, let apiConfig else {
            error = "Tailscale API not configured"
            return
        }
        isLoading = true
        error = nil
        do {
            try await importService.importFromAPI(
                client: apiClient,
                config: apiConfig,
                into: repository
            )
            nodes = try await repository.listNodes()
        } catch {
            self.error = error.localizedDescription
        }
        isLoading = false
    }

    public func saveManualNode(
        id: ExitNodeIdentifier,
        displayName: String,
        tailscaleIP: String?
    ) async {
        let node = ExitNode(
            id: id,
            displayName: displayName,
            tailscaleIP: tailscaleIP,
            source: .manual,
            createdAt: Date(),
            updatedAt: Date()
        )
        do {
            try await repository.saveNode(node)
            nodes = try await repository.listNodes()
        } catch {
            self.error = error.localizedDescription
        }
    }
}
