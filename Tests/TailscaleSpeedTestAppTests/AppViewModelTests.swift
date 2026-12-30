import Foundation
@testable import TailscaleSpeedTest
import TailscaleSpeedTestCore
import Testing

@Suite("AppViewModel")
@MainActor
struct AppViewModelTests {
    @Test("ExitNodeListModel loads saved nodes")
    func exitNodeListModelLoadsNodes() async throws {
        let repo = InMemoryExitNodeRepository()
        let model = ExitNodeListModel(repository: repo)

        let node = ExitNode(
            id: ExitNodeIdentifier(rawValue: "test-node"),
            displayName: "Test Node",
            source: .imported(provider: "tailscale"),
            createdAt: Date(),
            updatedAt: Date()
        )
        try await repo.saveNode(node)

        await model.loadNodes()
        #expect(model.nodes.count == 1)
        #expect(model.nodes[0].id.rawValue == "test-node")
        #expect(!model.isLoading)
    }

    @Test("BenchmarkConfigModel runs batch and saves result")
    func benchmarkConfigModelRunsBatch() async {
        let runner = StubBenchmarkRunner(stubResult: .failure(BenchmarkRunnerError.invalidResponse))
        let store = InMemoryResultsStore()
        let model = BenchmarkConfigModel(runner: runner, store: store)

        let node = ExitNode(
            id: ExitNodeIdentifier(rawValue: "n1"),
            displayName: "Node 1",
            source: .imported(provider: "tailscale"),
            createdAt: Date(),
            updatedAt: Date()
        )
        await model.runBatch(nodes: [node])
        #expect(!model.isRunning)
        #expect(model.currentBatch != nil)
    }

    @Test("ResultsHistoryModel loads empty state")
    func resultsHistoryModelLoadsEmpty() async {
        let store = InMemoryResultsStore()
        let model = ResultsHistoryModel(store: store)

        await model.loadBatches()
        #expect(model.batches.isEmpty)
        #expect(!model.isLoading)
    }

    @Test("CredentialSettingsModel does not persist edits until save")
    func credentialSettingsDiscardOnCancel() throws {
        let suiteName = "CredentialSettingsTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let store = InMemoryCredentialStore()
        let model = CredentialSettingsModel(defaults: defaults, credentialStore: store)
        model.tailnet = "unsaved.ts.net"
        model.benchmarkServerURL = "https://unsaved.example.com"
        model.apiKey = "tskey-placeholder"

        let reloaded = CredentialSettingsModel(defaults: defaults, credentialStore: store)
        #expect(reloaded.tailnet.isEmpty)
        #expect(reloaded.benchmarkServerURL == "https://speed.cloudflare.com")
        #expect(reloaded.apiKey.isEmpty)

        model.save()
        let saved = CredentialSettingsModel(defaults: defaults, credentialStore: store)
        #expect(saved.tailnet == "unsaved.ts.net")
        #expect(saved.benchmarkServerURL == "https://unsaved.example.com")
        #expect(saved.apiKey == "tskey-placeholder")
    }

    @Test("CredentialSettingsModel validates benchmark URL strictly")
    func credentialSettingsValidatesURL() throws {
        let suiteName = "CredentialSettingsURLTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let model = CredentialSettingsModel(defaults: defaults, credentialStore: InMemoryCredentialStore())
        model.tailnet = "example.ts.net"
        model.authMethod = .apiKey
        model.apiKey = "tskey-placeholder"
        model.benchmarkServerURL = "httpnotavalidurl"
        #expect(!model.isConfigured)

        model.benchmarkServerURL = "https://benchmark.example.com"
        #expect(model.isConfigured)
    }
}
