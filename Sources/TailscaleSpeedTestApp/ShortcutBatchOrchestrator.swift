import Foundation
import SwiftUI
import TailscaleSpeedTestCore
import UIKit

@Observable
@MainActor
final class ShortcutBatchOrchestrator {
    enum Phase: Equatable {
        case idle
        case waitingForSwitch(nodeName: String, current: Int, total: Int)
        case benchmarking(nodeName: String, current: Int, total: Int)
        case complete(BenchmarkBatch)
        case failed(String)
    }

    private static let stateKey = "shortcutBatchState"
    private static let shortcutNameKey = "shortcutBatchShortcutName"
    static let shared = ShortcutBatchOrchestrator()

    private var runner: BenchmarkRunner?
    private var store: ResultsStore?
    private var repository: ExitNodeRepository?

    var phase: Phase = .idle
    var shortcutName: String {
        get {
            UserDefaults.standard.string(forKey: Self.shortcutNameKey) ?? "Switch Tailscale Exit Node"
        }
        set {
            UserDefaults.standard.set(newValue, forKey: Self.shortcutNameKey)
        }
    }

    func configure(runner: BenchmarkRunner, store: ResultsStore, repository: ExitNodeRepository) {
        self.runner = runner
        self.store = store
        self.repository = repository
    }

    func startBatch(nodes: [ExitNode], configuration: BenchmarkConfiguration) {
        guard !nodes.isEmpty else { return }
        guard runner != nil, store != nil, repository != nil else {
            phase = .failed("Orchestrator not configured")
            return
        }

        let state = PersistedState(
            batchID: UUID(),
            nodeIDs: nodes.map(\.id.rawValue),
            switchTargets: nodes.map(\.displayName),
            currentIndex: 0,
            sampleCount: max(configuration.sampleCount, 1),
            timeout: max(configuration.timeoutInterval, 1),
            completedRuns: []
        )
        saveState(state)

        phase = .waitingForSwitch(
            nodeName: nodes[0].displayName,
            current: 1,
            total: nodes.count
        )
        openShortcut(state: state)
    }

    func handleCallback(url: URL) async {
        guard
            url.scheme == "tailscalespeedtest",
            url.host() == "batch",
            url.path() == "/continue" || url.path() == "/error" else { return }

        guard
            let state = loadState(),
            state.currentIndex >= 0,
            state.currentIndex < state.nodeIDs.count else
        {
            clearState()
            phase = .idle
            return
        }

        guard let runner, let store, let repository else {
            phase = .failed("Orchestrator not configured")
            clearState()
            return
        }

        if url.path() == "/error" {
            phase = .failed("Shortcut reported an error")
            clearState()
            return
        }

        await runCurrentStep(state: state, runner: runner, store: store, repository: repository)
    }

    func cancel() {
        clearState()
        phase = .idle
    }

    // MARK: - Private

    private func runCurrentStep(
        state: PersistedState,
        runner: BenchmarkRunner,
        store: ResultsStore,
        repository: ExitNodeRepository
    ) async {
        let currentNodeID = ExitNodeIdentifier(rawValue: state.nodeIDs[state.currentIndex])
        let nodeName = await (try? repository.node(id: currentNodeID))?.displayName ?? currentNodeID.rawValue

        phase = .benchmarking(
            nodeName: nodeName,
            current: state.currentIndex + 1,
            total: state.nodeIDs.count
        )

        let serverURL = UserDefaults.benchmarkServerURL
        let config = BenchmarkConfiguration(
            targetStrategy: .fixed(identifier: serverURL),
            sampleCount: max(state.sampleCount, 1),
            timeoutInterval: max(state.timeout, 1)
        )

        do {
            let run = try await runner.runBenchmark(for: currentNodeID, configuration: config)
            var completedRuns = state.completedRuns
            completedRuns.append(run)

            let nextIndex = state.currentIndex + 1
            if nextIndex < state.nodeIDs.count {
                advanceBatch(
                    state: state,
                    nextIndex: nextIndex,
                    completedRuns: completedRuns,
                    repository: repository
                )
                let nextNodeID = ExitNodeIdentifier(rawValue: state.nodeIDs[nextIndex])
                let nextNodeName = await (try? repository.node(id: nextNodeID))?.displayName ?? nextNodeID.rawValue
                phase = .waitingForSwitch(
                    nodeName: nextNodeName,
                    current: nextIndex + 1,
                    total: state.nodeIDs.count
                )
            } else {
                try await finishBatch(
                    state: state,
                    completedRuns: completedRuns,
                    config: config,
                    serverURL: serverURL
                )
            }
        } catch {
            phase = .failed("Benchmark failed: \(error.localizedDescription)")
            clearState()
        }
    }

    private func advanceBatch(
        state: PersistedState,
        nextIndex: Int,
        completedRuns: [BenchmarkRun],
        repository _: ExitNodeRepository
    ) {
        let nextState = PersistedState(
            batchID: state.batchID,
            nodeIDs: state.nodeIDs,
            switchTargets: state.switchTargets,
            currentIndex: nextIndex,
            sampleCount: state.sampleCount,
            timeout: state.timeout,
            completedRuns: completedRuns
        )
        saveState(nextState)
        openShortcut(state: nextState)
    }

    private func finishBatch(
        state: PersistedState,
        completedRuns: [BenchmarkRun],
        config: BenchmarkConfiguration,
        serverURL: String
    ) async throws {
        guard let store, let repository else { return }
        var names: [String: String] = [:]
        for nodeID in state.nodeIDs {
            let id = ExitNodeIdentifier(rawValue: nodeID)
            names[nodeID] = await (try? repository.node(id: id))?.displayName ?? nodeID
        }

        let finalBatch = BenchmarkBatch(
            id: state.batchID,
            testServer: UserDefaults.benchmarkHost(from: serverURL),
            configuration: config,
            runs: completedRuns,
            nodeNames: names
        )
        try await store.saveBatch(finalBatch)
        phase = .complete(finalBatch)
        clearState()
    }

    private func openShortcut(state: PersistedState) {
        guard state.switchTargets.indices.contains(state.currentIndex) else { return }
        let targetName = state.switchTargets[state.currentIndex]
        let encodedName = percentEncode(shortcutName)
        let encodedTarget = percentEncode(targetName)
        let encodedSuccess = percentEncode("tailscalespeedtest://batch/continue")
        let encodedError = percentEncode("tailscalespeedtest://batch/error")

        let urlString = "shortcuts://x-callback-url/run-shortcut" +
            "?name=\(encodedName)&input=text&text=\(encodedTarget)" +
            "&x-success=\(encodedSuccess)&x-error=\(encodedError)"

        guard let url = URL(string: urlString) else { return }
        UIApplication.shared.open(url)
    }

    private func percentEncode(_ raw: String) -> String {
        raw.addingPercentEncoding(withAllowedCharacters: .urlQueryValueAllowed) ?? raw
    }

    private func saveState(_ state: PersistedState) {
        if let data = try? JSONEncoder().encode(state) {
            UserDefaults.standard.set(data, forKey: Self.stateKey)
        }
    }

    private func loadState() -> PersistedState? {
        guard let data = UserDefaults.standard.data(forKey: Self.stateKey) else { return nil }
        return try? JSONDecoder().decode(PersistedState.self, from: data)
    }

    private func clearState() {
        UserDefaults.standard.removeObject(forKey: Self.stateKey)
    }
}

private struct PersistedState: Codable {
    let batchID: UUID
    let nodeIDs: [String]
    let switchTargets: [String]
    let currentIndex: Int
    let sampleCount: Int
    let timeout: TimeInterval
    let completedRuns: [BenchmarkRun]
}

private extension CharacterSet {
    static let urlQueryValueAllowed: CharacterSet = {
        var allowed = CharacterSet.urlQueryAllowed
        allowed.remove(charactersIn: "&+=")
        return allowed
    }()
}
