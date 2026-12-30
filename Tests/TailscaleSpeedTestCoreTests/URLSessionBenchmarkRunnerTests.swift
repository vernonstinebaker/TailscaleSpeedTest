import Foundation
@testable import TailscaleSpeedTestCore
import Testing

private final class StubURLProtocol: URLProtocol {
    nonisolated(unsafe) static var requestHandler:
        ((URLRequest) throws -> (HTTPURLResponse, Data))?

    override static func canInit(with _: URLRequest) -> Bool {
        true
    }

    override static func canonicalRequest(for request: URLRequest) -> URLRequest {
        request
    }

    override func startLoading() {
        guard let handler = Self.requestHandler else {
            client?.urlProtocolDidFinishLoading(self)
            return
        }
        do {
            let (response, data) = try handler(request)
            client?.urlProtocol(
                self, didReceive: response, cacheStoragePolicy: .notAllowed
            )
            client?.urlProtocol(self, didLoad: data)
            client?.urlProtocolDidFinishLoading(self)
        } catch {
            client?.urlProtocol(self, didFailWithError: error)
        }
    }

    override func stopLoading() {}
}

@Suite(.serialized)
struct URLSessionBenchmarkRunnerTests {
    private static func okResponse(for request: URLRequest) throws -> HTTPURLResponse {
        let url = try #require(request.url)
        return try #require(HTTPURLResponse(
            url: url,
            statusCode: 200,
            httpVersion: nil,
            headerFields: nil
        ))
    }

    @Test
    func runnerReturnsSuccessfulRun() async throws {
        defer { StubURLProtocol.requestHandler = nil }
        let pingResponse = Data("{}".utf8)
        let downloadData = Data(repeating: 0, count: 125_000)
        let uploadResponse = Data("{}".utf8)

        StubURLProtocol.requestHandler = { request in
            let url = request.url?.absoluteString ?? ""
            if url.hasSuffix("/ping") {
                return try (Self.okResponse(for: request), pingResponse)
            } else if url.hasSuffix("/download/1m") {
                return try (Self.okResponse(for: request), downloadData)
            } else if url.hasSuffix("/upload") {
                return try (Self.okResponse(for: request), uploadResponse)
            }
            throw BenchmarkRunnerError.invalidResponse
        }

        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [StubURLProtocol.self]
        let runner = URLSessionBenchmarkRunner(session: URLSession(configuration: config))

        let configuration = BenchmarkConfiguration(
            targetStrategy: .fixed(identifier: "https://benchmark.example.com"),
            sampleCount: 1,
            timeoutInterval: 17
        )

        let run = try await runner.runBenchmark(
            for: ExitNodeIdentifier(rawValue: "test-node"),
            configuration: configuration
        )

        #expect(run.samples.count == 1)
        #expect(run.exitNodeID == ExitNodeIdentifier(rawValue: "test-node"))
        #expect(run.samples[0].outcome == .success)
    }

    @Test
    func runnerAppliesTimeoutToRequestsAndRejectsLookalikeCloudflareHost() async throws {
        defer { StubURLProtocol.requestHandler = nil }
        let lock = NSLock()
        nonisolated(unsafe) var capturedRequests: [URLRequest] = []

        StubURLProtocol.requestHandler = { request in
            lock.withLock { capturedRequests.append(request) }
            let url = request.url?.path ?? ""
            if url == "/ping" || url == "/upload" {
                return try (Self.okResponse(for: request), Data("{}".utf8))
            } else if url == "/download/1m" {
                return try (Self.okResponse(for: request), Data(repeating: 0, count: 16000))
            }
            throw BenchmarkRunnerError.invalidResponse
        }

        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [StubURLProtocol.self]
        let runner = URLSessionBenchmarkRunner(session: URLSession(configuration: config))

        let configuration = BenchmarkConfiguration(
            targetStrategy: .fixed(identifier: "https://evilcloudflare.com"),
            sampleCount: 1,
            timeoutInterval: 17
        )

        let run = try await runner.runBenchmark(
            for: ExitNodeIdentifier(rawValue: "test-node"),
            configuration: configuration
        )

        #expect(run.samples.first?.outcome == .success)
        let requests = lock.withLock { capturedRequests }
        #expect(requests.count == 3)
        #expect(requests.allSatisfy { $0.url?.host() == "evilcloudflare.com" })
        #expect(requests.allSatisfy { $0.timeoutInterval == 17 })
    }

    @Test
    func runnerReturnsFailedSampleOnNetworkError() async throws {
        defer { StubURLProtocol.requestHandler = nil }
        StubURLProtocol.requestHandler = { _ in
            throw URLError(.notConnectedToInternet)
        }

        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [StubURLProtocol.self]
        let runner = URLSessionBenchmarkRunner(session: URLSession(configuration: config))

        let configuration = BenchmarkConfiguration(
            targetStrategy: .fixed(identifier: "https://benchmark.example.com"),
            sampleCount: 1,
            timeoutInterval: 30
        )

        let run = try await runner.runBenchmark(
            for: ExitNodeIdentifier(rawValue: "test-node"),
            configuration: configuration
        )

        #expect(run.samples.count == 1)
        #expect(run.samples[0].outcome != .success)
    }

    @Test
    func runnerProducesMultipleSamples() async throws {
        defer { StubURLProtocol.requestHandler = nil }
        let pingResponse = Data("{}".utf8)
        let downloadData = Data(repeating: 0, count: 125_000)
        let uploadResponse = Data("{}".utf8)

        StubURLProtocol.requestHandler = { request in
            let url = request.url?.absoluteString ?? ""
            if url.hasSuffix("/ping") {
                return try (Self.okResponse(for: request), pingResponse)
            } else if url.hasSuffix("/download/1m") {
                return try (Self.okResponse(for: request), downloadData)
            } else if url.hasSuffix("/upload") {
                return try (Self.okResponse(for: request), uploadResponse)
            }
            throw BenchmarkRunnerError.invalidResponse
        }

        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [StubURLProtocol.self]
        let runner = URLSessionBenchmarkRunner(session: URLSession(configuration: config))

        let configuration = BenchmarkConfiguration(
            targetStrategy: .fixed(identifier: "https://benchmark.example.com"),
            sampleCount: 3,
            timeoutInterval: 30
        )

        let run = try await runner.runBenchmark(
            for: ExitNodeIdentifier(rawValue: "test-node"),
            configuration: configuration
        )

        #expect(run.samples.count == 3)
        for sample in run.samples {
            #expect(sample.outcome == .success)
        }
    }

    @Test
    func runnerPropagatesCancellation() async {
        defer { StubURLProtocol.requestHandler = nil }
        StubURLProtocol.requestHandler = { _ in
            throw CancellationError()
        }

        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [StubURLProtocol.self]
        let runner = URLSessionBenchmarkRunner(session: URLSession(configuration: config))

        let configuration = BenchmarkConfiguration(
            targetStrategy: .fixed(identifier: "https://benchmark.example.com"),
            sampleCount: 1,
            timeoutInterval: 30
        )

        let task = Task {
            try await runner.runBenchmark(
                for: ExitNodeIdentifier(rawValue: "test-node"),
                configuration: configuration
            )
        }
        task.cancel()

        await #expect(throws: CancellationError.self) {
            try await task.value
        }
    }
}
