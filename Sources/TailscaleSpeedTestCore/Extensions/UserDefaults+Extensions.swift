import Foundation

public extension UserDefaults {
    static var benchmarkServerURL: String {
        get {
            standard.string(forKey: "benchmark_server_url") ?? "https://speed.cloudflare.com"
        }
        set {
            standard.set(newValue, forKey: "benchmark_server_url")
        }
    }
}
