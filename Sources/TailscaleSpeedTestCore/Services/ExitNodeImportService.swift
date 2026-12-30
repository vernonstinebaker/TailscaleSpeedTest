import Foundation

public struct ExitNodeImportService: Sendable {
    public init() {}

    public func importFromAPI(
        client: TailscaleAPIClient,
        config: TailscaleAPIConfiguration,
        into repository: ExitNodeRepository
    ) async throws {
        let dtos = try await client.fetchDevices(tailnet: config.tailnet, apiKey: config.apiKey)
        let routesMap = try await fetchRoutes(for: dtos, client: client, apiKey: config.apiKey)
        try await importAndMerge(dtos, routes: routesMap, into: repository)
    }

    public func importFromAPI(
        client: TailscaleAPIClient,
        tokenProvider: TailscaleTokenProvider,
        tailnet: String,
        into repository: ExitNodeRepository
    ) async throws {
        let token = try await tokenProvider.accessToken()
        let dtos = try await client.fetchDevices(tailnet: tailnet, apiKey: token)
        let routesMap = try await fetchRoutes(for: dtos, client: client, apiKey: token)
        try await importAndMerge(dtos, routes: routesMap, into: repository)
    }

    private func fetchRoutes(
        for dtos: [TailscaleDeviceDTO],
        client: TailscaleAPIClient,
        apiKey: String
    ) async throws -> [String: DeviceRoutesResponse] {
        var result: [String: DeviceRoutesResponse] = [:]
        for dto in dtos {
            do {
                let routes = try await client.fetchDeviceRoutes(deviceID: dto.id, apiKey: apiKey)
                result[dto.id] = routes
            } catch {
                // If routes endpoint fails, fall back to list API data
                result[dto.id] = DeviceRoutesResponse(
                    advertisedRoutes: dto.advertisedRoutes ?? [],
                    enabledRoutes: dto.enabledRoutes ?? []
                )
            }
        }
        return result
    }

    public func importAndMerge(
        _ dtos: [TailscaleDeviceDTO],
        routes: [String: DeviceRoutesResponse],
        into repository: ExitNodeRepository
    ) async throws {
        let imported = mapDTOsToExitNodes(dtos, routes: routes)
        let existing = try await repository.listNodes()

        var manualIDs: Set<ExitNodeIdentifier> = []
        for node in existing {
            if node.source == .manual {
                manualIDs.insert(node.id)
            } else {
                try await repository.deleteNode(id: node.id)
            }
        }

        // Preserve manual entries and manual overrides when an imported device shares the same ID.
        for node in imported where !manualIDs.contains(node.id) {
            try await repository.saveNode(node)
        }
    }

    public func mapDTOsToExitNodes(
        _ dtos: [TailscaleDeviceDTO],
        routes: [String: DeviceRoutesResponse] = [:]
    ) -> [ExitNode] {
        dtos
            .filter { Self.isExitNodeCandidate($0, routes: routes[$0.id]) }
            .map { dto in
                let now = Date()
                let identifier = ExitNodeIdentifier(rawValue: dto.nodeId ?? dto.id)
                let rawDisplayName = dto.hostname ?? dto.name ?? dto.id
                let displayName = rawDisplayName.components(separatedBy: ".").first ?? rawDisplayName
                let ip = dto.addresses?.first
                let deviceRoutes = routes[dto.id]

                let capability = ExitNodeCapability(
                    isExitNode: hasEnabledExitRoute(dto, routes: deviceRoutes),
                    isSubnetRouter: hasSubnetRoutes(dto, routes: deviceRoutes)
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

    public static func isExitNodeCandidate(
        _ device: TailscaleDeviceDTO,
        routes: DeviceRoutesResponse? = nil
    ) -> Bool {
        let advertised = routes?.advertisedRoutes ?? device.advertisedRoutes ?? []
        let enabled = routes?.enabledRoutes ?? device.enabledRoutes ?? []
        let hasExitRoutes = advertised.contains("0.0.0.0/0") || advertised.contains("::/0")
            || enabled.contains("0.0.0.0/0") || enabled.contains("::/0")
        let hasTags = device.tags?.contains(where: { $0 == "tag:exit-node" || $0.hasPrefix("tag:exit-node:") }) ?? false
        return hasExitRoutes || hasTags || !advertised.isEmpty || !enabled.isEmpty
    }

    private func hasEnabledExitRoute(
        _ device: TailscaleDeviceDTO,
        routes: DeviceRoutesResponse? = nil
    ) -> Bool {
        let enabled = routes?.enabledRoutes ?? device.enabledRoutes ?? []
        return enabled.contains("0.0.0.0/0") || enabled.contains("::/0")
    }

    private func hasSubnetRoutes(
        _ device: TailscaleDeviceDTO,
        routes: DeviceRoutesResponse? = nil
    ) -> Bool {
        let advertised = routes?.advertisedRoutes ?? device.advertisedRoutes ?? []
        let filtered = advertised.filter { $0 != "0.0.0.0/0" && $0 != "::/0" }
        return !filtered.isEmpty
    }
}
