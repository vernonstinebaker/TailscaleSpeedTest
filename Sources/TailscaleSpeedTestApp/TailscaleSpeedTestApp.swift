import SwiftUI
import TailscaleSpeedTestCore

@main
struct TailscaleSpeedTestApp: App {
    private let dependencies = AppDependencies()

    var body: some Scene {
        WindowGroup {
            RootView(dependencies: dependencies)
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
    let runner: BenchmarkRunner
    let store: ResultsStore
    let repository: ExitNodeRepository
    let listModel: ExitNodeListModel
    let configModel: BenchmarkConfigModel
    let historyModel: ResultsHistoryModel

    init() {
        let repo: ExitNodeRepository
        let paths = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)
        if let documentsDirectory = paths.first {
            let fileURL = documentsDirectory.appendingPathComponent("exit_nodes.json")
            do {
                repo = try JSONFileExitNodeRepository(url: fileURL)
            } catch {
                repo = InMemoryExitNodeRepository()
            }
        } else {
            repo = InMemoryExitNodeRepository()
        }
        let runner = URLSessionBenchmarkRunner()
        let importService = ExitNodeImportService()

        let store: ResultsStore
        do {
            store = try SwiftDataResultsStore()
        } catch {
            store = InMemoryResultsStore()
        }

        self.runner = runner
        self.store = store
        repository = repo
        listModel = ExitNodeListModel(
            repository: repo,
            importService: importService,
            apiClient: URLSessionTailscaleAPIClient()
        )
        configModel = BenchmarkConfigModel(runner: runner, store: store)
        historyModel = ResultsHistoryModel(store: store)

        ShortcutBatchOrchestrator.shared.configure(
            runner: runner,
            store: store,
            repository: repo
        )
    }
}
