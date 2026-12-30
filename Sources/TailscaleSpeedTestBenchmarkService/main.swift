import Foundation
import Hummingbird
import struct NIOCore.ByteBuffer

@main
struct TailscaleSpeedTestBenchmarkService {
    private static let maxDownloadBytes = 100_000_000
    private static let maxUploadBytes = 10_000_000
    private static let downloadChunkBytes = 64 * 1024

    static func main() async throws {
        let host = ProcessInfo.processInfo.environment["BENCHMARK_HOST"] ?? "127.0.0.1"
        let portString = ProcessInfo.processInfo.environment["BENCHMARK_PORT"] ?? "9387"
        guard let port = Int(portString), (1 ... 65535).contains(port) else {
            print("Invalid BENCHMARK_PORT: \(portString)")
            return
        }

        let app = Application(
            router: makeRouter(),
            configuration: .init(address: .hostname(host, port: port))
        )

        print("TailscaleSpeedTestBenchmarkService starting on \(host):\(port)")
        try await app.runService()
    }

    private static func makeRouter() -> Router<BasicRequestContext> {
        let router = Router()
        router.get("/ping") { _, _ -> Response in
            let body = #"{"status":"ok","timestamp":"\#(Date().ISO8601Format())"}"#
            var response = Response(status: .ok, body: .init(byteBuffer: .init(string: body)))
            response.headers[.contentType] = "application/json"
            response.headers[.cacheControl] = "no-store"
            return response
        }

        router.get("/download/:size") { _, context -> Response in
            guard
                let sizeParam = context.parameters.get("size"),
                let size = parseSize(sizeParam) else
            {
                return Response(status: .badRequest)
            }
            return makeDownloadResponse(size: size)
        }

        router.post("/upload") { request, _ -> Response in
            do {
                let buffer = try await request.body.collect(upTo: maxUploadBytes)
                let body = #"{"bytes_received":\#(buffer.readableBytes)}"#
                var response = Response(status: .ok, body: .init(byteBuffer: .init(string: body)))
                response.headers[.contentType] = "application/json"
                response.headers[.cacheControl] = "no-store"
                return response
            } catch {
                return Response(status: .contentTooLarge)
            }
        }
        return router
    }

    private static func makeDownloadResponse(size: Int) -> Response {
        let chunk = Data(repeating: 0, count: min(downloadChunkBytes, size))
        let body = ResponseBody(contentLength: size) { writer in
            var remaining = size
            while remaining > 0 {
                let count = min(remaining, chunk.count)
                let buffer = ByteBuffer(bytes: count == chunk.count ? chunk : chunk.prefix(count))
                try await writer.write(buffer)
                remaining -= count
            }
            try await writer.finish(nil)
        }
        var response = Response(status: .ok, body: body)
        response.headers[.contentType] = "application/octet-stream"
        response.headers[.cacheControl] = "no-store, no-cache, must-revalidate"
        response.headers[.contentLength] = size.description
        return response
    }

    static func parseSize(_ raw: String) -> Int? {
        guard !raw.isEmpty else { return nil }
        let multiplier: Int
        let numericPart: Substring
        if raw.hasSuffix("m") || raw.hasSuffix("M") {
            multiplier = 1_000_000
            numericPart = raw.dropLast()
        } else {
            multiplier = 1
            numericPart = raw[...]
        }
        guard
            !numericPart.isEmpty, numericPart.allSatisfy(\.isASCII), numericPart.allSatisfy(\.isNumber),
            let value = Int(numericPart), value > 0 else
        {
            return nil
        }
        let (total, overflow) = value.multipliedReportingOverflow(by: multiplier)
        guard !overflow, total <= maxDownloadBytes else { return nil }
        return total
    }
}
