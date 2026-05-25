import Foundation

public actor URLSessionBenchmarkRunner: BenchmarkRunner {
    private let session: URLSession
    private let resolver: BenchmarkTargetResolver

    public init(session: URLSession = .shared, resolver: BenchmarkTargetResolver = .init()) {
        self.session = session
        self.resolver = resolver
    }

    public func runBenchmark(
        for exitNodeID: ExitNodeIdentifier,
        configuration: BenchmarkConfiguration
    ) async throws -> BenchmarkRun {
        let target = try resolver.resolve(configuration.targetStrategy)

        let startedAt = Date()
        var samples: [BenchmarkSample] = []

        for _ in 0 ..< max(configuration.sampleCount, 1) {
            try Task.checkCancellation()
            let sample = try await measureSample(
                exitNodeID: exitNodeID,
                target: target,
                timeout: configuration.timeoutInterval
            )
            samples.append(sample)
        }

        return BenchmarkRun(
            exitNodeID: exitNodeID,
            configuration: configuration,
            samples: samples,
            verificationState: .unknown,
            createdAt: startedAt
        )
    }

    private func measureSample(
        exitNodeID: ExitNodeIdentifier,
        target: BenchmarkTarget,
        timeout: TimeInterval
    ) async throws -> BenchmarkSample {
        let sampleStartedAt = Date()

        do {
            let (latency, download, upload) = try await withThrowingTaskGroup(of: MeasurementResult.self) { group in
                var latency: Double?
                var download: Double?
                var upload: Double?

                group.addTask {
                    try await self.measureLatency(target: target, timeout: timeout)
                }
                group.addTask {
                    try await self.measureDownload(target: target, timeout: timeout)
                }
                group.addTask {
                    try await self.measureUpload(target: target, timeout: timeout)
                }

                for try await result in group {
                    switch result.type {
                    case .latency: latency = result.value
                    case .download: download = result.value
                    case .upload: upload = result.value
                    }
                }

                return (latency, download, upload)
            }

            let sampleEndedAt = Date()

            return BenchmarkSample(
                exitNodeID: exitNodeID,
                targetIdentifier: target.identifier,
                startedAt: sampleStartedAt,
                endedAt: sampleEndedAt,
                latencyMilliseconds: latency,
                downloadMbps: download,
                uploadMbps: upload,
                outcome: .success
            )
        } catch {
            let sampleEndedAt = Date()
            return BenchmarkSample(
                exitNodeID: exitNodeID,
                targetIdentifier: target.identifier,
                startedAt: sampleStartedAt,
                endedAt: sampleEndedAt,
                latencyMilliseconds: nil,
                downloadMbps: nil,
                uploadMbps: nil,
                outcome: .failure(reason: error.localizedDescription)
            )
        }
    }

    private func measureLatency(target: BenchmarkTarget, timeout _: TimeInterval) async throws -> MeasurementResult {
        let pingURL = target.url.appendingPathComponent("ping")
        let start = Date()
        let (_, response) = try await session.data(from: pingURL)
        let elapsed = Date().timeIntervalSince(start) * 1000
        guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
            throw BenchmarkRunnerError.invalidResponse
        }
        return MeasurementResult(type: .latency, value: elapsed)
    }

    private func measureDownload(target: BenchmarkTarget, timeout _: TimeInterval) async throws -> MeasurementResult {
        let downloadURL = target.url.appendingPathComponent("download/1m")
        let start = Date()
        let (data, response) = try await session.data(from: downloadURL)
        let elapsed = Date().timeIntervalSince(start)
        guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
            throw BenchmarkRunnerError.invalidResponse
        }
        let bytes = Double(data.count) * 8
        let megabits = bytes / 1_000_000
        let mbps = elapsed > 0 ? megabits / elapsed : 0
        return MeasurementResult(type: .download, value: mbps)
    }

    private func measureUpload(target: BenchmarkTarget, timeout _: TimeInterval) async throws -> MeasurementResult {
        let uploadURL = target.url.appendingPathComponent("upload")
        let payload = Data(repeating: 0, count: 1_000_000)
        var request = URLRequest(url: uploadURL)
        request.httpMethod = "POST"
        request.httpBody = payload
        request.setValue("application/octet-stream", forHTTPHeaderField: "Content-Type")

        let start = Date()
        let (_, response) = try await session.data(for: request)
        let elapsed = Date().timeIntervalSince(start)
        guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
            throw BenchmarkRunnerError.invalidResponse
        }
        let bytes = Double(payload.count) * 8
        let megabits = bytes / 1_000_000
        let mbps = elapsed > 0 ? megabits / elapsed : 0
        return MeasurementResult(type: .upload, value: mbps)
    }
}

public enum BenchmarkRunnerError: Error, Sendable {
    case invalidResponse
}

private struct MeasurementResult {
    enum MeasurementType {
        case latency
        case download
        case upload
    }

    let type: MeasurementType
    let value: Double
}

private extension URLSession {
    func data(for request: URLRequest) async throws -> (Data, URLResponse) {
        try await data(for: request, delegate: nil)
    }
}
