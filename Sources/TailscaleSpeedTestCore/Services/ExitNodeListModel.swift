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
    private var tokenProvider: TailscaleTokenProvider?
    private var tailnet: String?

    public init(
        repository: ExitNodeRepository,
        importService: ExitNodeImportService? = nil,
        apiClient: TailscaleAPIClient? = nil,
        apiConfig: TailscaleAPIConfiguration? = nil,
        tokenProvider: TailscaleTokenProvider? = nil,
        tailnet: String? = nil
    ) {
        self.repository = repository
        self.importService = importService
        self.apiClient = apiClient
        self.apiConfig = apiConfig
        self.tokenProvider = tokenProvider
        self.tailnet = tailnet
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

    public func importFromAPI() async {
        guard let importService, let apiClient else {
            error = "Tailscale API not configured"
            return
        }

        if let tokenProvider {
            isLoading = true
            error = nil
            do {
                try await importService.importFromAPI(
                    client: apiClient,
                    tokenProvider: tokenProvider,
                    tailnet: "-",
                    into: repository
                )
                nodes = try await repository.listNodes()
                if !nodes.isEmpty {
                    importResultMessage = "Imported \(nodes.count) device\(nodes.count == 1 ? "" : "s")"
                } else {
                    importResultMessage = "No devices found in tailnet"
                }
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
        } catch {
            self.error = error.localizedDescription
        }
        isLoading = false
    }

}
