import SwiftUI
import TailscaleSpeedTestCore

struct RootView: View {
    private let listModel: ExitNodeListModel
    private let configModel: BenchmarkConfigModel
    private let historyModel: ResultsHistoryModel

    init() {
        let repo = InMemoryExitNodeRepository()
        let store = InMemoryResultsStore()
        let runner = URLSessionBenchmarkRunner()
        let importService = ExitNodeImportService()

        listModel = ExitNodeListModel(repository: repo, importService: importService)
        configModel = BenchmarkConfigModel(runner: runner, store: store, repository: repo)
        historyModel = ResultsHistoryModel(store: store)
    }

    var body: some View {
        TabView {
            NavigationStack {
                NodeListView(model: listModel)
                    .navigationDestination(for: ExitNode.self) { node in
                        NodeDetailView(node: node)
                    }
            }
            .tabItem {
                Label("Nodes", systemImage: "network")
            }

            BenchmarkConfigView(model: configModel, listModel: listModel)
                .tabItem {
                    Label("Benchmark", systemImage: "speedometer")
                }

            NavigationStack {
                ResultsHistoryView(model: historyModel)
                    .navigationDestination(for: BenchmarkRun.self) { run in
                        RunDetailView(run: run)
                    }
            }
            .tabItem {
                Label("History", systemImage: "clock.arrow.circlepath")
            }
        }
    }
}

private struct NodeDetailView: View {
    let node: ExitNode

    var body: some View {
        List {
            Section("Info") {
                row("Name", node.displayName)
                row("Identifier", node.id.rawValue)
                if let ip = node.tailscaleIP {
                    row("Tailscale IP", ip)
                }
                sourceRow(node.source)
            }
            Section("Capabilities") {
                row("Exit Node", node.capability.isExitNode ? "Yes" : "No")
                row("Subnet Router", node.capability.isSubnetRouter ? "Yes" : "No")
            }
        }
        .navigationTitle(node.displayName)
    }

    private func row(_ label: String, _ value: String) -> some View {
        HStack {
            Text(label)
            Spacer()
            Text(value)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private func sourceRow(_ source: ExitNodeSource) -> some View {
        switch source {
        case .manual:
            row("Source", "Manual")
        case let .imported(provider):
            row("Source", "Imported (\(provider))")
        }
    }
}
