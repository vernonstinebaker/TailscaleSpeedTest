import Foundation
import Hummingbird
import struct NIOCore.ByteBuffer

@main
struct TailscaleSpeedTestBenchmarkService {
    static func main() async throws {
        let host = ProcessInfo.processInfo.environment["BENCHMARK_HOST"] ?? "127.0.0.1"
        let portString = ProcessInfo.processInfo.environment["BENCHMARK_PORT"] ?? "9387"
        guard let port = Int(portString) else {
            print("Invalid BENCHMARK_PORT: \(portString)")
            return
        }

        let router = Router()
        router.get("/ping") { _, _ -> Response in
            let body = #"{"status":"ok","timestamp":"\#(Date().ISO8601Format())"}"#
            var response = Response(
                status: .ok,
                body: .init(byteBuffer: .init(string: body))
            )
            response.headers[.contentType] = "application/json"
            response.headers[.cacheControl] = "no-store"
            return response
        }

        router.get("/download/:size") { _, context -> Response in
            guard let sizeParam = context.parameters.get("size"),
                  let size = parseSize(sizeParam)
            else {
                return Response(status: .badRequest)
            }
            let data = Data(repeating: 0, count: size)
            var response = Response(
                status: .ok,
                body: .init(byteBuffer: .init(bytes: data))
            )
            response.headers[.contentType] = "application/octet-stream"
            response.headers[.cacheControl] = "no-store, no-cache, must-revalidate"
            response.headers[.contentLength] = size.description
            return response
        }

        router.post("/upload") { request, _ -> Response in
            let buffer = try await request.body.collect(upTo: 10_000_000)
            let body = #"{"bytes_received":\#(buffer.readableBytes)}"#
            var response = Response(
                status: .ok,
                body: .init(byteBuffer: .init(string: body))
            )
            response.headers[.contentType] = "application/json"
            response.headers[.cacheControl] = "no-store"
            return response
        }

        let app = Application(
            router: router,
            configuration: .init(
                address: .hostname(host, port: port)
            )
        )

        print("TailscaleSpeedTestBenchmarkService starting on \(host):\(port)")
        try await app.runService()
    }

    private static func parseSize(_ raw: String) -> Int? {
        if raw.hasSuffix("m") || raw.hasSuffix("M") {
            let number = String(raw.dropLast())
            guard let value = Int(number) else { return nil }
            return value * 1_000_000
        }
        return Int(raw)
    }
}
