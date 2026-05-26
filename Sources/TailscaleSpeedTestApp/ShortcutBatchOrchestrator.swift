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
        guard let runner, let store, let repository else {
            phase = .failed("Orchestrator not configured")
            return
        }

        let nodeIDs = nodes.map(\.id.rawValue)
        let nodeIPs = nodes.map { $0.displayName }
        let state = PersistedState(
            batchID: UUID(),
            nodeIDs: nodeIDs,
            nodeIPs: nodeIPs,
            currentIndex: 0,
            sampleCount: configuration.sampleCount,
            timeout: configuration.timeoutInterval,
            completedRunIDs: []
        )
        saveState(state)

        let firstNode = nodes[0]
        phase = .waitingForSwitch(
            nodeName: firstNode.displayName,
            current: 1,
            total: nodes.count
        )
        openShortcut(state: state)
    }

    func handleCallback(url: URL) async {
        guard url.scheme == "tailscalespeedtest",
              url.host == "batch",
              url.path == "/continue" || url.path == "/error"
        else { return }

        guard let state = loadState() else {
            phase = .idle
            return
        }

        guard let runner, let store, let repository else {
            phase = .failed("Orchestrator not configured")
            clearState()
            return
        }

        if url.path == "/error" {
            phase = .failed("Shortcut reported an error")
            clearState()
            return
        }

        let currentNodeID = ExitNodeIdentifier(rawValue: state.nodeIDs[state.currentIndex])
        let nodeName = (try? await repository.node(id: currentNodeID))?.displayName ?? currentNodeID.rawValue

        phase = .benchmarking(
            nodeName: nodeName,
            current: state.currentIndex + 1,
            total: state.nodeIDs.count
        )

        let config = BenchmarkConfiguration(
            targetStrategy: .fixed(identifier: UserDefaults.benchmarkServerURL),
            sampleCount: state.sampleCount,
            timeoutInterval: state.timeout
        )

        do {
            let run = try await runner.runBenchmark(for: currentNodeID, configuration: config)
            try await store.saveRun(run)

            var completedRunIDs = state.completedRunIDs
            completedRunIDs.append(run.id.uuidString)

            let nextIndex = state.currentIndex + 1
            if nextIndex < state.nodeIDs.count {
                let nextState = PersistedState(
                    batchID: state.batchID,
                    nodeIDs: state.nodeIDs,
                    nodeIPs: state.nodeIPs,
                    currentIndex: nextIndex,
                    sampleCount: state.sampleCount,
                    timeout: state.timeout,
                    completedRunIDs: completedRunIDs
                )
                saveState(nextState)

                let nextNodeID = ExitNodeIdentifier(rawValue: state.nodeIDs[nextIndex])
                let nextNodeName = (try? await repository.node(id: nextNodeID))?.displayName ?? nextNodeID.rawValue
                phase = .waitingForSwitch(
                    nodeName: nextNodeName,
                    current: nextIndex + 1,
                    total: state.nodeIDs.count
                )
                openShortcut(state: nextState)
            } else {
                var runs: [BenchmarkRun] = []
                for runIDString in completedRunIDs {
                    if let runID = UUID(uuidString: runIDString),
                       let run = try await store.run(id: runID)
                    {
                        runs.append(run)
                    }
                }

                var names: [String: String] = [:]
                for nodeID in state.nodeIDs {
                    let id = ExitNodeIdentifier(rawValue: nodeID)
                    names[nodeID] = (try? await repository.node(id: id))?.displayName ?? nodeID
                }

                let serverHost = URL(string: UserDefaults.benchmarkServerURL)?.host ?? UserDefaults.benchmarkServerURL
                let finalBatch = BenchmarkBatch(
                    id: state.batchID,
                    testServer: serverHost,
                    configuration: config,
                    runs: runs,
                    nodeNames: names
                )
                try await store.saveBatch(finalBatch)
                phase = .complete(finalBatch)
                clearState()
            }
        } catch {
            phase = .failed("Benchmark failed: \(error.localizedDescription)")
            clearState()
        }
    }

    func cancel() {
        clearState()
        phase = .idle
    }

    // MARK: - Private

    private func openShortcut(state: PersistedState) {
        let ip = state.nodeIPs[state.currentIndex]
        let encodedName = shortcutName.addingPercentEncoding(withAllowedCharacters: .urlQueryValueAllowed) ?? shortcutName
        let encodedIP = ip.addingPercentEncoding(withAllowedCharacters: .urlQueryValueAllowed) ?? ip
        let encodedSuccess = "tailscalespeedtest://batch/continue".addingPercentEncoding(withAllowedCharacters: .urlQueryValueAllowed) ?? ""
        let encodedError = "tailscalespeedtest://batch/error".addingPercentEncoding(withAllowedCharacters: .urlQueryValueAllowed) ?? ""

        let urlString = "shortcuts://x-callback-url/run-shortcut" +
            "?name=\(encodedName)&input=text&text=\(encodedIP)" +
            "&x-success=\(encodedSuccess)&x-error=\(encodedError)"

        guard let url = URL(string: urlString) else { return }
        UIApplication.shared.open(url)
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
    let nodeIPs: [String]
    let currentIndex: Int
    let sampleCount: Int
    let timeout: TimeInterval
    let completedRunIDs: [String]
}

private extension CharacterSet {
    static let urlQueryValueAllowed: CharacterSet = {
        var allowed = CharacterSet.urlQueryAllowed
        allowed.remove(charactersIn: "&+=")
        return allowed
    }()
}
