import Foundation

public actor URLSessionBenchmarkRunner: BenchmarkRunner {
    private let session: URLSession
    private let resolver: BenchmarkTargetResolver

    public init(session: URLSession? = nil, resolver: BenchmarkTargetResolver = .init()) {
        if let session {
            self.session = session
        } else {
            let config = URLSessionConfiguration.ephemeral
            config.requestCachePolicy = .reloadIgnoringLocalAndRemoteCacheData
            config.urlCache = nil
            self.session = URLSession(configuration: config)
        }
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
        let isCloudflare = target.url.host?.contains("cloudflare.com") ?? false
        let pingURL = isCloudflare ?
            URL(string: "https://speed.cloudflare.com/__down?bytes=0")! :
            target.url.appendingPathComponent("ping")

        let start = Date()
        let (_, response) = try await session.data(from: pingURL)
        let elapsed = Date().timeIntervalSince(start) * 1000
        guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
            throw BenchmarkRunnerError.invalidResponse
        }
        return MeasurementResult(type: .latency, value: elapsed)
    }

    private func measureDownload(target: BenchmarkTarget, timeout _: TimeInterval) async throws -> MeasurementResult {
        let isCloudflare = target.url.host?.contains("cloudflare.com") ?? false
        let connectionCount = isCloudflare ? 4 : 1
        let payloadBytes = isCloudflare ? 25_000_000 : 1_000_000 // 25MB per connection for CF

        let start = Date()
        let totalBytes = try await withThrowingTaskGroup(of: Int.self) { group in
            for _ in 0 ..< connectionCount {
                let downloadURL = isCloudflare ?
                    URL(string: "https://speed.cloudflare.com/__down?bytes=\(payloadBytes)")! :
                    target.url.appendingPathComponent("download/1m")

                group.addTask {
                    let (localURL, response) = try await self.session.download(from: downloadURL)
                    defer {
                        try? FileManager.default.removeItem(at: localURL)
                    }
                    guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
                        throw BenchmarkRunnerError.invalidResponse
                    }
                    return localURL.fileSize ?? 0
                }
            }

            var total = 0
            for try await bytes in group {
                total += bytes
            }
            return total
        }

        let elapsed = Date().timeIntervalSince(start)
        let bits = Double(totalBytes) * 8
        let megabits = bits / 1_000_000
        let mbps = elapsed > 0 ? megabits / elapsed : 0
        return MeasurementResult(type: .download, value: mbps)
    }

    private func measureUpload(target: BenchmarkTarget, timeout _: TimeInterval) async throws -> MeasurementResult {
        let isCloudflare = target.url.host?.contains("cloudflare.com") ?? false
        let connectionCount = isCloudflare ? 2 : 1
        let payloadSize = isCloudflare ? 10_000_000 : 5_000_000 // 10MB per connection for CF

        var tempURLs: [URL] = []
        for _ in 0 ..< connectionCount {
            let tempURL = FileManager.default.temporaryDirectory
                .appendingPathComponent(UUID().uuidString)
            let payload = Data(repeating: 0, count: payloadSize)
            try payload.write(to: tempURL)
            tempURLs.append(tempURL)
        }
        defer {
            for url in tempURLs {
                try? FileManager.default.removeItem(at: url)
            }
        }

        let uploadURL = isCloudflare ?
            URL(string: "https://speed.cloudflare.com/__up")! :
            target.url.appendingPathComponent("upload")

        let start = Date()
        let totalBytes = try await withThrowingTaskGroup(of: Int.self) { group in
            for tempURL in tempURLs {
                group.addTask {
                    var request = URLRequest(url: uploadURL)
                    request.httpMethod = "POST"
                    request.setValue("application/octet-stream", forHTTPHeaderField: "Content-Type")

                    let (_, response) = try await self.session.upload(for: request, fromFile: tempURL)
                    guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
                        throw BenchmarkRunnerError.invalidResponse
                    }
                    return payloadSize
                }
            }

            var total = 0
            for try await bytes in group {
                total += bytes
            }
            return total
        }

        let elapsed = Date().timeIntervalSince(start)
        let bits = Double(totalBytes) * 8
        let megabits = bits / 1_000_000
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

private extension URL {
    var fileSize: Int? {
        (try? FileManager.default.attributesOfItem(atPath: path))?[.size] as? Int
    }
}
