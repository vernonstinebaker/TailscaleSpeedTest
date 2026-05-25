import Foundation

@main
struct TailscaleSpeedTestBenchmarkService {
    static func main() async {
        let host = ProcessInfo.processInfo.environment["BENCHMARK_HOST"] ?? "127.0.0.1"
        let port = ProcessInfo.processInfo.environment["BENCHMARK_PORT"] ?? "9387"

        print("TailscaleSpeedTestBenchmarkService scaffold")
        print("Expected deployment: Caddy -> \(host):\(port)")
        print("Implement GET /ping, GET /download/{size}, and POST /upload per docs/BenchmarkHost.md")
    }
}
