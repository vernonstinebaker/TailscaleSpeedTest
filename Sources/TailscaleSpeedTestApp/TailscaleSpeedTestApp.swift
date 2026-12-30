import OSLog
import SwiftUI
import TailscaleSpeedTestCore

@main
struct TailscaleSpeedTestApp: App {
    private let dependencies = AppDependencies()

    var body: some Scene {
        WindowGroup {
            RootView(dependencies: dependencies)
                .tint(AppTheme.accent)
                .onOpenURL { url in
                    Task {
                        await ShortcutBatchOrchestrator.shared.handleCallback(url: url)
                    }
                }
        }
    }
}

@MainActor
struct AppDependencies {
    private static let logger = Logger(subsystem: "plus.agility.TailscaleSpeedTest", category: "app-dependencies")

    let isDemoMode: Bool
    let isUITesting: Bool
    let runner: BenchmarkRunner
    let store: ResultsStore
    let repository: ExitNodeRepository
    let listModel: ExitNodeListModel
    let configModel: BenchmarkConfigModel
    let historyModel: ResultsHistoryModel

    init(
        isDemoMode: Bool = DemoFixtureData.isEnabled,
        isUITesting: Bool = ProcessInfo.processInfo.arguments.contains("UI-TESTING")
    ) {
        self.isDemoMode = isDemoMode
        self.isUITesting = isUITesting
        let services: Services = if isDemoMode {
            Self.makeDemoServices()
        } else if isUITesting {
            Services(
                repository: InMemoryExitNodeRepository(),
                store: InMemoryResultsStore(),
                runner: StubBenchmarkRunner(stubResult: .failure(BenchmarkRunnerError.invalidResponse))
            )
        } else {
            Self.makeLiveServices()
        }
        runner = services.runner
        store = services.store
        repository = services.repository
        listModel = ExitNodeListModel(
            repository: services.repository,
            importService: ExitNodeImportService(),
            apiClient: URLSessionTailscaleAPIClient()
        )
        configModel = BenchmarkConfigModel(
            runner: services.runner,
            store: services.store,
            serverURLProvider: {
                isDemoMode ? DemoFixtureData.demoServerURL : UserDefaults.benchmarkServerURL
            }
        )
        historyModel = ResultsHistoryModel(store: services.store)

        if !isDemoMode, !isUITesting {
            ShortcutBatchOrchestrator.shared.configure(
                runner: services.runner,
                store: services.store,
                repository: services.repository
            )
        }
    }

    private struct Services {
        let repository: ExitNodeRepository
        let store: ResultsStore
        let runner: BenchmarkRunner
    }

    private static func makeDemoServices() -> Services {
        let demoNodes = DemoFixtureData.makeNodes()
        let demoBatches = DemoFixtureData.makeBatches()
        let memoryRepo = InMemoryExitNodeRepository(initialNodes: demoNodes)
        let memoryStore = InMemoryResultsStore(initialBatches: demoBatches)
        let runner: BenchmarkRunner = if let demoRun = demoBatches.first?.runs.first {
            StubBenchmarkRunner(stubResult: .success(demoRun))
        } else {
            StubBenchmarkRunner(stubResult: .failure(BenchmarkRunnerError.invalidResponse))
        }
        return Services(repository: memoryRepo, store: memoryStore, runner: runner)
    }

    private static func makeLiveServices() -> Services {
        let repo: ExitNodeRepository
        if let documentsDirectory = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first {
            let fileURL = documentsDirectory.appendingPathComponent("exit_nodes.json")
            do {
                repo = try JSONFileExitNodeRepository(url: fileURL)
            } catch {
                logger.error("Failed to open exit_nodes.json: \(error.localizedDescription)")
                repo = InMemoryExitNodeRepository()
            }
        } else {
            repo = InMemoryExitNodeRepository()
        }

        let store: ResultsStore
        do {
            store = try SwiftDataResultsStore()
        } catch {
            logger.error("Failed to initialize SwiftDataResultsStore: \(error.localizedDescription)")
            store = InMemoryResultsStore()
        }
        return Services(repository: repo, store: store, runner: URLSessionBenchmarkRunner())
    }
}
