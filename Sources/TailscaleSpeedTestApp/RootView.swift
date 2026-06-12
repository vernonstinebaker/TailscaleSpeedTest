import SwiftUI
import TailscaleSpeedTestCore

struct RootView: View {
    private let dependencies: AppDependencies
    @State private var showingCredentialSettings = false
    @State private var showingOnboarding = false

    init(dependencies: AppDependencies) {
        self.dependencies = dependencies
    }

    var body: some View {
        TabView {
            NavigationStack {
                NodeListView(
                    model: dependencies.listModel,
                    runner: dependencies.runner,
                    store: dependencies.store
                )
                .navigationDestination(for: ExitNode.self) { node in
                    SingleNodeBenchmarkView(
                        node: node,
                        runner: dependencies.runner,
                        store: dependencies.store
                    )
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

            BenchmarkConfigView(
                model: dependencies.configModel,
                listModel: dependencies.listModel,
                runner: dependencies.runner,
                store: dependencies.store
            )
            .tabItem {
                Label("Benchmark", systemImage: "speedometer")
            }

            NavigationStack {
                ResultsHistoryView(model: dependencies.historyModel)
            }
            .tabItem {
                Label("History", systemImage: "clock.arrow.circlepath")
            }
        }
        .sheet(isPresented: $showingCredentialSettings) {
            CredentialSettingsView { settingsModel in
                let provider = settingsModel.buildTokenProvider()
                let tailnet = settingsModel.tailnet.isEmpty ? nil : settingsModel.tailnet
                dependencies.listModel.updateCredentials(tokenProvider: provider, tailnet: tailnet)
                Task {
                    try? await Task.sleep(for: .seconds(0.5))
                    await dependencies.listModel.importFromAPI()
                }
            }
        }
        .sheet(isPresented: $showingOnboarding) {
            OnboardingView { settingsModel in
                let provider = settingsModel.buildTokenProvider()
                let tailnet = settingsModel.tailnet.isEmpty ? nil : settingsModel.tailnet
                dependencies.listModel.updateCredentials(tokenProvider: provider, tailnet: tailnet)
                Task {
                    try? await Task.sleep(for: .seconds(0.5))
                    await dependencies.listModel.importFromAPI()
                }
            }
        }
        .onAppear {
            let model = CredentialSettingsModel()
            if model.isConfigured {
                dependencies.listModel.updateCredentials(
                    tokenProvider: model.buildTokenProvider(),
                    tailnet: model.tailnet.isEmpty ? nil : model.tailnet
                )
                Task { await dependencies.listModel.importFromAPI() }
            } else {
                showingOnboarding = true
            }
        }
    }
}
