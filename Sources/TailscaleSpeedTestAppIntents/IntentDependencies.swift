import AppIntents
import Foundation
import TailscaleSpeedTestCore

public struct IntentDependencies: Sendable {
    public var repository: ExitNodeRepository
    public var runner: BenchmarkRunner
    public var store: ResultsStore

    public init(
        repository: ExitNodeRepository,
        runner: BenchmarkRunner,
        store: ResultsStore
    ) {
        self.repository = repository
        self.runner = runner
        self.store = store
    }
}

public extension IntentDependencies {
    nonisolated(unsafe) static var current: IntentDependencies = {
        let store: ResultsStore
        do {
            store = try SwiftDataResultsStore()
        } catch {
            store = InMemoryResultsStore()
        }
        let paths = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)
        let repository: ExitNodeRepository
        if let documentsDirectory = paths.first {
            let fileURL = documentsDirectory.appendingPathComponent("exit_nodes.json")
            do {
                repository = try JSONFileExitNodeRepository(url: fileURL)
            } catch {
                repository = InMemoryExitNodeRepository()
            }
        } else {
            repository = InMemoryExitNodeRepository()
        }

        return IntentDependencies(
            repository: repository,
            runner: URLSessionBenchmarkRunner(),
            store: store
        )
    }()
}
