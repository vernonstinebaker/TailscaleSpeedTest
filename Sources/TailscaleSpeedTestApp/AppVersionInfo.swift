import Foundation

enum AppVersionInfo {
    static var shortVersion: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0.0.0"
    }

    static var buildNumber: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "0"
    }

    static var gitCommit: String {
        Bundle.main.object(forInfoDictionaryKey: "GitCommit") as? String ?? "unknown"
    }

    /// Formats the fleet version stamp: `YYYY.M.D (YYYYMMDDNN, abc1234)`.
    static var formattedDisplay: String {
        "\(shortVersion) (\(buildNumber), \(gitCommit))"
    }
}
