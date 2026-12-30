import Foundation

public extension UserDefaults {
    static let benchmarkServerURLKey = "benchmark_server_url"
    static let defaultBenchmarkServerURL = "https://speed.cloudflare.com"

    static var benchmarkServerURL: String {
        get {
            standard.string(forKey: benchmarkServerURLKey) ?? defaultBenchmarkServerURL
        }
        set {
            standard.set(newValue, forKey: benchmarkServerURLKey)
        }
    }

    static func benchmarkHost(from urlString: String) -> String {
        URL(string: urlString)?.host() ?? urlString
    }

    static func isValidBenchmarkServerURL(_ urlString: String) -> Bool {
        let trimmed = urlString.trimmingCharacters(in: .whitespacesAndNewlines)
        guard
            let url = URL(string: trimmed),
            let scheme = url.scheme?.lowercased(),
            scheme == "http" || scheme == "https",
            let host = url.host(),
            !host.isEmpty else
        {
            return false
        }
        return true
    }
}
