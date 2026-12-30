import Foundation

public actor URLSessionBenchmarkRunner: BenchmarkRunner {
    private static let cloudflareHost = "speed.cloudflare.com"
    private static let uploadChunkSize = 64 * 1024

    private let session: URLSession
    private let resolver: BenchmarkTargetResolver
    private let clock = ContinuousClock()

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
                timeout: max(configuration.timeoutInterval, 1)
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
            try Task.checkCancellation()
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
        } catch is CancellationError {
            throw CancellationError()
        } catch let urlError as URLError where urlError.code == .cancelled {
            throw CancellationError()
        } catch {
            if Task.isCancelled {
                throw CancellationError()
            }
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

    private func isCloudflareTarget(_ target: BenchmarkTarget) -> Bool {
        target.url.host()?.lowercased() == Self.cloudflareHost
    }

    private func makeCloudflareURL(_ string: String) throws -> URL {
        guard let url = URL(string: string) else {
            throw BenchmarkRunnerError.invalidResponse
        }
        return url
    }

    private func measureLatency(target: BenchmarkTarget, timeout: TimeInterval) async throws -> MeasurementResult {
        let pingURL = if isCloudflareTarget(target) {
            try makeCloudflareURL("https://speed.cloudflare.com/__down?bytes=0")
        } else {
            target.url.appendingPathComponent("ping")
        }

        var request = URLRequest(url: pingURL)
        request.timeoutInterval = timeout
        request.cachePolicy = .reloadIgnoringLocalAndRemoteCacheData

        let start = clock.now
        let (_, response) = try await session.data(for: request)
        let elapsedMs = Self.milliseconds(from: start.duration(to: clock.now))
        guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
            throw BenchmarkRunnerError.invalidResponse
        }
        return MeasurementResult(type: .latency, value: elapsedMs)
    }

    private func measureDownload(target: BenchmarkTarget, timeout: TimeInterval) async throws -> MeasurementResult {
        let isCloudflare = isCloudflareTarget(target)
        let connectionCount = isCloudflare ? 4 : 1
        let payloadBytes = isCloudflare ? 25_000_000 : 1_000_000
        let downloadURL = if isCloudflare {
            try makeCloudflareURL("https://speed.cloudflare.com/__down?bytes=\(payloadBytes)")
        } else {
            target.url.appendingPathComponent("download/1m")
        }

        let start = clock.now
        let totalBytes = try await withThrowingTaskGroup(of: Int.self) { group in
            for _ in 0 ..< connectionCount {
                var request = URLRequest(url: downloadURL)
                request.timeoutInterval = timeout
                request.cachePolicy = .reloadIgnoringLocalAndRemoteCacheData

                group.addTask {
                    let (localURL, response) = try await self.session.download(for: request)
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

        let elapsedSeconds = Self.seconds(from: start.duration(to: clock.now))
        let megabits = (Double(totalBytes) * 8) / 1_000_000
        let mbps = elapsedSeconds > 0 ? megabits / elapsedSeconds : 0
        return MeasurementResult(type: .download, value: mbps)
    }

    private func measureUpload(target: BenchmarkTarget, timeout: TimeInterval) async throws -> MeasurementResult {
        let isCloudflare = isCloudflareTarget(target)
        let connectionCount = isCloudflare ? 2 : 1
        let payloadSize = isCloudflare ? 10_000_000 : 5_000_000

        let tempURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("tst-upload-\(UUID().uuidString).bin")
        try Self.writeZeroFilledFile(at: tempURL, byteCount: payloadSize)
        defer {
            try? FileManager.default.removeItem(at: tempURL)
        }

        let uploadURL = if isCloudflare {
            try makeCloudflareURL("https://speed.cloudflare.com/__up")
        } else {
            target.url.appendingPathComponent("upload")
        }

        let start = clock.now
        let totalBytes = try await withThrowingTaskGroup(of: Int.self) { group in
            for _ in 0 ..< connectionCount {
                var request = URLRequest(url: uploadURL)
                request.httpMethod = "POST"
                request.timeoutInterval = timeout
                request.cachePolicy = .reloadIgnoringLocalAndRemoteCacheData
                request.setValue("application/octet-stream", forHTTPHeaderField: "Content-Type")

                group.addTask {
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

        let elapsedSeconds = Self.seconds(from: start.duration(to: clock.now))
        let megabits = (Double(totalBytes) * 8) / 1_000_000
        let mbps = elapsedSeconds > 0 ? megabits / elapsedSeconds : 0
        return MeasurementResult(type: .upload, value: mbps)
    }

    private static func writeZeroFilledFile(at url: URL, byteCount: Int) throws {
        FileManager.default.createFile(atPath: url.path, contents: nil)
        let handle = try FileHandle(forWritingTo: url)
        defer { try? handle.close() }

        let chunk = Data(repeating: 0, count: min(uploadChunkSize, byteCount))
        var remaining = byteCount
        while remaining > 0 {
            let count = min(remaining, chunk.count)
            if count == chunk.count {
                try handle.write(contentsOf: chunk)
            } else {
                try handle.write(contentsOf: chunk.prefix(count))
            }
            remaining -= count
        }
    }

    private static func seconds(from duration: Duration) -> Double {
        let components = duration.components
        return Double(components.seconds) + Double(components.attoseconds) / 1e18
    }

    private static func milliseconds(from duration: Duration) -> Double {
        seconds(from: duration) * 1000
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
