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
    @Test
    func runnerReturnsSuccessfulRun() async throws {
        let pingResponse = Data("{}".utf8)
        let downloadData = Data(repeating: 0, count: 125_000)
        let uploadResponse = Data("{}".utf8)

        StubURLProtocol.requestHandler = { request in
            let url = request.url?.absoluteString ?? ""
            if url.hasSuffix("/ping") {
                return (
                    HTTPURLResponse(
                        url: request.url!, statusCode: 200,
                        httpVersion: nil, headerFields: nil
                    )!,
                    pingResponse
                )
            } else if url.hasSuffix("/download/1m") {
                return (
                    HTTPURLResponse(
                        url: request.url!, statusCode: 200,
                        httpVersion: nil, headerFields: nil
                    )!,
                    downloadData
                )
            } else if url.hasSuffix("/upload") {
                return (
                    HTTPURLResponse(
                        url: request.url!, statusCode: 200,
                        httpVersion: nil, headerFields: nil
                    )!,
                    uploadResponse
                )
            }
            throw BenchmarkRunnerError.invalidResponse
        }

        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [StubURLProtocol.self]
        let session = URLSession(configuration: config)
        let runner = URLSessionBenchmarkRunner(session: session)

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
        #expect(run.exitNodeID == ExitNodeIdentifier(rawValue: "test-node"))
        let sample = run.samples[0]
        #expect(sample.outcome == .success)
        #expect(run.configuration.sampleCount == 1)
    }

    @Test
    func runnerReturnsFailedSampleOnNetworkError() async throws {
        StubURLProtocol.requestHandler = { _ in
            throw URLError(.notConnectedToInternet)
        }

        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [StubURLProtocol.self]
        let session = URLSession(configuration: config)
        let runner = URLSessionBenchmarkRunner(session: session)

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
        let pingResponse = Data("{}".utf8)
        let downloadData = Data(repeating: 0, count: 125_000)
        let uploadResponse = Data("{}".utf8)

        StubURLProtocol.requestHandler = { request in
            let url = request.url?.absoluteString ?? ""
            if url.hasSuffix("/ping") {
                return (
                    HTTPURLResponse(
                        url: request.url!, statusCode: 200,
                        httpVersion: nil, headerFields: nil
                    )!,
                    pingResponse
                )
            } else if url.hasSuffix("/download/1m") {
                return (
                    HTTPURLResponse(
                        url: request.url!, statusCode: 200,
                        httpVersion: nil, headerFields: nil
                    )!,
                    downloadData
                )
            } else if url.hasSuffix("/upload") {
                return (
                    HTTPURLResponse(
                        url: request.url!, statusCode: 200,
                        httpVersion: nil, headerFields: nil
                    )!,
                    uploadResponse
                )
            }
            throw BenchmarkRunnerError.invalidResponse
        }

        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [StubURLProtocol.self]
        let session = URLSession(configuration: config)
        let runner = URLSessionBenchmarkRunner(session: session)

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
}
