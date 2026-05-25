import Foundation

public struct ExitNodeImportService: Sendable {
    public init() {}

    public func importFromAPI(
        client: TailscaleAPIClient,
        config: TailscaleAPIConfiguration,
        into repository: ExitNodeRepository
    ) async throws {
        let dtos = try await client.fetchDevices(tailnet: config.tailnet, apiKey: config.apiKey)
        try await importAndMerge(dtos, into: repository)
    }

    public func importFromAPI(
        client: TailscaleAPIClient,
        tokenProvider: TailscaleTokenProvider,
        tailnet: String,
        into repository: ExitNodeRepository
    ) async throws {
        let dtos = try await client.fetchDevices(tailnet: tailnet, tokenProvider: tokenProvider)
        try await importAndMerge(dtos, into: repository)
    }

    public func importAndMerge(
        _ dtos: [TailscaleDeviceDTO],
        into repository: ExitNodeRepository
    ) async throws {
        let imported = mapDTOsToExitNodes(dtos)
        let importedIDs = Set(imported.map(\.id))

        let existing = try await repository.listNodes()
        for node in existing {
            if node.source == .imported(provider: "tailscale"), !importedIDs.contains(node.id) {
                try await repository.deleteNode(id: node.id)
            }
        }

        for node in imported {
            if let existing = try await repository.node(id: node.id) {
                if existing.source != .manual {
                    try await repository.updateNode(node)
                }
            } else {
                try await repository.saveNode(node)
            }
        }
    }

    public func mapDTOsToExitNodes(_ dtos: [TailscaleDeviceDTO]) -> [ExitNode] {
        dtos
            .filter { Self.isExitNodeCandidate($0) }
            .map { dto in
                let now = Date()
                let identifier = ExitNodeIdentifier(rawValue: dto.nodeId ?? dto.id)
                let displayName = dto.hostname ?? dto.name ?? dto.id
                let ip = dto.addresses?.first

                let capability = ExitNodeCapability(
                    isExitNode: hasEnabledExitRoute(dto),
                    isSubnetRouter: hasSubnetRoutes(dto)
                )

                return ExitNode(
                    id: identifier,
                    displayName: displayName,
                    tailscaleDeviceName: dto.name,
                    tailscaleIP: ip,
                    region: nil,
                    note: nil,
                    source: .imported(provider: "tailscale"),
                    capability: capability,
                    createdAt: now,
                    updatedAt: now
                )
            }
    }

    public static func isExitNodeCandidate(_ device: TailscaleDeviceDTO) -> Bool {
        guard let tags = device.tags else { return false }
        guard tags.contains(where: { $0 == "tag:exit-node" || $0.hasPrefix("tag:exit-node:") }) else {
            return false
        }
        guard let enabled = device.enabledRoutes else { return false }
        return enabled.contains("0.0.0.0/0") || enabled.contains("::/0")
    }

    private func hasEnabledExitRoute(_ device: TailscaleDeviceDTO) -> Bool {
        guard let enabled = device.enabledRoutes else { return false }
        return enabled.contains("0.0.0.0/0") || enabled.contains("::/0")
    }

    private func hasSubnetRoutes(_ device: TailscaleDeviceDTO) -> Bool {
        guard let routes = device.advertisedRoutes else { return false }
        let filtered = routes.filter { $0 != "0.0.0.0/0" && $0 != "::/0" }
        return !filtered.isEmpty
    }
}
