import Foundation

@MainActor
@Observable
public class ExitNodeListModel {
    public var nodes: [ExitNode] = []
    public var isLoading = false
    public var error: String?
    public var importResultMessage: String?

    private let repository: ExitNodeRepository
    private let importService: ExitNodeImportService?
    private let apiClient: TailscaleAPIClient?
    private let apiConfig: TailscaleAPIConfiguration?
    private let validator: ExitNodeValidation
    private var tokenProvider: TailscaleTokenProvider?
    private var tailnet: String?

    public init(
        repository: ExitNodeRepository,
        importService: ExitNodeImportService? = nil,
        apiClient: TailscaleAPIClient? = nil,
        apiConfig: TailscaleAPIConfiguration? = nil,
        tokenProvider: TailscaleTokenProvider? = nil,
        tailnet: String? = nil,
        validator: ExitNodeValidation = ExitNodeValidation()
    ) {
        self.repository = repository
        self.importService = importService
        self.apiClient = apiClient
        self.apiConfig = apiConfig
        self.tokenProvider = tokenProvider
        self.tailnet = tailnet
        self.validator = validator
    }

    public func updateCredentials(
        tokenProvider: TailscaleTokenProvider?,
        tailnet: String?
    ) {
        self.tokenProvider = tokenProvider
        self.tailnet = tailnet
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

    public func addManualNode(_ node: ExitNode) async throws {
        try await validator.validateForSave(node, in: repository)
        try await repository.saveNode(node)
        nodes = try await repository.listNodes()
    }

    public func updateManualNode(_ node: ExitNode) async throws {
        try await validator.validateForUpdate(node, in: repository)
        try await repository.updateNode(node)
        nodes = try await repository.listNodes()
    }

    public func deleteNode(id: ExitNodeIdentifier) async {
        do {
            try await repository.deleteNode(id: id)
            nodes = try await repository.listNodes()
        } catch {
            self.error = error.localizedDescription
        }
    }

    public func importFromAPI() async {
        guard let importService, let apiClient else {
            error = "Tailscale API not configured"
            return
        }

        if let tokenProvider {
            let trimmedTailnet = tailnet?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            let effectiveTailnet = trimmedTailnet.isEmpty ? "-" : trimmedTailnet
            isLoading = true
            error = nil
            do {
                try await importService.importFromAPI(
                    client: apiClient,
                    tokenProvider: tokenProvider,
                    tailnet: effectiveTailnet,
                    into: repository
                )
                nodes = try await repository.listNodes()
                updateImportResultMessage()
            } catch {
                self.error = error.localizedDescription
            }
            isLoading = false
            return
        }

        guard let apiConfig else {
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
            updateImportResultMessage()
        } catch {
            self.error = error.localizedDescription
        }
        isLoading = false
    }

    private func updateImportResultMessage() {
        if !nodes.isEmpty {
            importResultMessage = "Imported \(nodes.count) device\(nodes.count == 1 ? "" : "s")"
        } else {
            importResultMessage = "No devices found in tailnet"
        }
    }
}
