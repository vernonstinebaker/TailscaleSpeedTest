import SwiftUI
import TailscaleSpeedTestCore

struct RootView: View {
    private let dependencies: AppDependencies
    @State private var showingCredentialSettings = false
    @State private var showingOnboarding = false
    @State private var didCheckInitialState = false
    @AppStorage("has_dismissed_onboarding")
    private var hasDismissedOnboarding = false

    init(dependencies: AppDependencies) {
        self.dependencies = dependencies
    }

    var body: some View {
        TabView {
            NavigationStack {
                NodeListView(
                    model: dependencies.listModel,
                    onOpenSettings: { showingCredentialSettings = true }
                )
                .navigationDestination(for: ExitNode.self) { node in
                    SingleNodeBenchmarkView(
                        node: node,
                        runner: dependencies.runner,
                        store: dependencies.store,
                        serverURLProvider: {
                            dependencies.isDemoMode ? DemoFixtureData.demoServerURL : UserDefaults.benchmarkServerURL
                        }
                    )
                }
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) {
                        Button {
                            showingCredentialSettings = true
                        } label: {
                            Image(systemName: "gearshape")
                        }
                        .accessibilityLabel("Settings")
                        .accessibilityIdentifier("settings-button")
                    }
                }
            }
            .tabItem {
                Label("Nodes", systemImage: "network")
            }

            NavigationStack {
                BenchmarkConfigView(
                    model: dependencies.configModel,
                    listModel: dependencies.listModel,
                    runner: dependencies.runner,
                    store: dependencies.store
                )
            }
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
                applyCredentialsAndImport(from: settingsModel)
            }
            .presentationSizing(.page)
        }
        .sheet(isPresented: $showingOnboarding) {
            OnboardingView(
                onSave: { settingsModel in
                    hasDismissedOnboarding = true
                    applyCredentialsAndImport(from: settingsModel)
                },
                onSkip: {
                    hasDismissedOnboarding = true
                }
            )
            .presentationSizing(.page)
        }
        .task {
            guard !didCheckInitialState else { return }
            didCheckInitialState = true

            await dependencies.listModel.loadNodes()
            await dependencies.historyModel.loadBatches()

            if ProcessInfo.processInfo.arguments.contains("--demo-onboarding") {
                showingOnboarding = true
                return
            }

            if dependencies.isDemoMode || dependencies.isUITesting {
                return
            }

            let settings = CredentialSettingsModel()
            if settings.isConfigured {
                dependencies.listModel.updateCredentials(
                    tokenProvider: settings.buildTokenProvider(),
                    tailnet: settings.tailnet.isEmpty ? nil : settings.tailnet
                )
                await dependencies.listModel.importFromAPI()
            } else if dependencies.listModel.nodes.isEmpty, !hasDismissedOnboarding {
                showingOnboarding = true
            }
        }
    }

    private func applyCredentialsAndImport(from settingsModel: CredentialSettingsModel) {
        let provider = settingsModel.buildTokenProvider()
        let tailnet = settingsModel.tailnet.isEmpty ? nil : settingsModel.tailnet
        dependencies.listModel.updateCredentials(tokenProvider: provider, tailnet: tailnet)
        guard provider != nil else { return }
        Task {
            await dependencies.listModel.importFromAPI()
        }
    }
}
