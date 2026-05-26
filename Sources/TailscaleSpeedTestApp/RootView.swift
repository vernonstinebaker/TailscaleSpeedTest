import SwiftUI
import TailscaleSpeedTestCore

struct RootView: View {
    private let listModel: ExitNodeListModel
    private let configModel: BenchmarkConfigModel
    private let historyModel: ResultsHistoryModel
    private let runner: BenchmarkRunner
    private let store: ResultsStore
    @State private var showingCredentialSettings = false

    init() {
        let repo = InMemoryExitNodeRepository()
        let runner = URLSessionBenchmarkRunner()
        let importService = ExitNodeImportService()

        let store: ResultsStore
        do {
            store = try SwiftDataResultsStore()
        } catch {
            store = InMemoryResultsStore()
        }
        self.store = store
        self.runner = runner
        listModel = ExitNodeListModel(
            repository: repo,
            importService: importService,
            apiClient: URLSessionTailscaleAPIClient()
        )
        configModel = BenchmarkConfigModel(runner: runner, store: store)
        historyModel = ResultsHistoryModel(store: store)
    }

    var body: some View {
        TabView {
            NavigationStack {
                NodeListView(model: listModel, runner: runner, store: store)
                    .navigationDestination(for: ExitNode.self) { node in
                        SingleNodeBenchmarkView(node: node, runner: runner, store: store)
                    }
                    .toolbar {
                        ToolbarItem(placement: .primaryAction) {
                            Button("Settings", systemImage: "gearshape") {
                                showingCredentialSettings = true
                            }
                            .accessibilityIdentifier("settings-button")
                        }
                    }
            }
            .tabItem {
                Label("Nodes", systemImage: "network")
            }

            BenchmarkConfigView(model: configModel, listModel: listModel, runner: runner, store: store)
                .tabItem {
                    Label("Benchmark", systemImage: "speedometer")
                }

            NavigationStack {
                ResultsHistoryView(model: historyModel)
            }
            .tabItem {
                Label("History", systemImage: "clock.arrow.circlepath")
            }
        }
        .sheet(isPresented: $showingCredentialSettings) {
            CredentialSettingsView { settingsModel in
                let provider = settingsModel.buildTokenProvider()
                let tailnet = settingsModel.tailnet.isEmpty ? nil : settingsModel.tailnet
                listModel.updateCredentials(tokenProvider: provider, tailnet: tailnet)
                Task {
                    try? await Task.sleep(for: .seconds(0.5))
                    await listModel.importFromAPI()
                }
            }
        }
        .onAppear {
            let model = CredentialSettingsModel()
            if model.isConfigured {
                listModel.updateCredentials(
                    tokenProvider: model.buildTokenProvider(),
                    tailnet: model.tailnet.isEmpty ? nil : model.tailnet
                )
                Task { await listModel.importFromAPI() }
            }
        }
    }
}
