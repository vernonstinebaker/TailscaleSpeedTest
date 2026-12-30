import AppIntents
import Foundation
import OSLog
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
    private static let logger = Logger(subsystem: "plus.agility.TailscaleSpeedTest", category: "intent-dependencies")

    static let current: IntentDependencies = {
        let store: ResultsStore
        do {
            store = try SwiftDataResultsStore()
        } catch {
            logger.error("IntentDependencies failed to open SwiftDataResultsStore: \(error.localizedDescription)")
            store = InMemoryResultsStore()
        }
        let paths = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)
        let repository: ExitNodeRepository
        if let documentsDirectory = paths.first {
            let fileURL = documentsDirectory.appendingPathComponent("exit_nodes.json")
            do {
                repository = try JSONFileExitNodeRepository(url: fileURL)
            } catch {
                logger.error("IntentDependencies failed to open exit_nodes.json: \(error.localizedDescription)")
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
