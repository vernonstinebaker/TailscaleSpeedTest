import Foundation

public actor StubBenchmarkRunner: BenchmarkRunner {
    public var stubResult: Result<BenchmarkRun, Error>

    public init(stubResult: Result<BenchmarkRun, Error>) {
        self.stubResult = stubResult
    }

    public func runBenchmark(
        for _: ExitNodeIdentifier,
        configuration _: BenchmarkConfiguration
    ) async throws -> BenchmarkRun {
        switch stubResult {
        case let .success(run):
            return run
        case let .failure(error):
            throw error
        }
    }
}
