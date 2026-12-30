import Foundation
import TailscaleSpeedTestCore

@MainActor
@Observable
final class CredentialSettingsModel {
    enum AuthMethod: String, CaseIterable {
        case apiKey = "API Key"
        case oauth = "OAuth (Client Credentials)"
    }

    var tailnet = ""
    var authMethod: AuthMethod = .oauth
    var benchmarkServerURL = UserDefaults.defaultBenchmarkServerURL
    var apiKey = ""
    var oauthClientID = ""
    var oauthClientSecret = ""
    var errorMessage: String?

    private let defaults: UserDefaults
    private let credentialStore: CredentialStore

    var isBenchmarkURLValid: Bool {
        UserDefaults.isValidBenchmarkServerURL(benchmarkServerURL)
    }

    var isConfigured: Bool {
        let hasAuth: Bool = switch authMethod {
        case .apiKey:
            !apiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        case .oauth:
            !oauthClientID.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
                !oauthClientSecret.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        }
        return !tailnet.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
            isBenchmarkURLValid &&
            hasAuth
    }

    init(
        defaults: UserDefaults = .standard,
        credentialStore: CredentialStore = KeychainCredentialStore()
    ) {
        self.defaults = defaults
        self.credentialStore = credentialStore
        load()
    }

    func buildTokenProvider() -> TailscaleTokenProvider? {
        guard isConfigured else { return nil }
        switch authMethod {
        case .apiKey:
            return APIKeyTokenProvider(apiKey: apiKey.trimmingCharacters(in: .whitespacesAndNewlines))
        case .oauth:
            return OAuthTokenProvider(
                clientID: oauthClientID.trimmingCharacters(in: .whitespacesAndNewlines),
                clientSecret: oauthClientSecret.trimmingCharacters(in: .whitespacesAndNewlines)
            )
        }
    }

    @discardableResult
    func save() -> Bool {
        errorMessage = nil
        let trimmedTailnet = tailnet.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedURL = benchmarkServerURL.trimmingCharacters(in: .whitespacesAndNewlines)
        guard UserDefaults.isValidBenchmarkServerURL(trimmedURL) else {
            errorMessage = "Enter a valid http:// or https:// benchmark target URL."
            return false
        }

        do {
            try credentialStore.storeCredential(
                apiKey.trimmingCharacters(in: .whitespacesAndNewlines),
                for: apiKeyCredentialKey
            )
            try credentialStore.storeCredential(
                oauthClientID.trimmingCharacters(in: .whitespacesAndNewlines),
                for: oauthIDCredentialKey
            )
            try credentialStore.storeCredential(
                oauthClientSecret.trimmingCharacters(in: .whitespacesAndNewlines),
                for: oauthSecretCredentialKey
            )
        } catch {
            errorMessage = error.localizedDescription
            return false
        }

        tailnet = trimmedTailnet
        benchmarkServerURL = trimmedURL
        defaults.set(trimmedTailnet, forKey: tailnetKey)
        defaults.set(authMethod.rawValue, forKey: authMethodKey)
        defaults.set(trimmedURL, forKey: UserDefaults.benchmarkServerURLKey)
        return true
    }

    func load() {
        tailnet = defaults.string(forKey: tailnetKey) ?? ""
        if
            let raw = defaults.string(forKey: authMethodKey),
            let method = AuthMethod(rawValue: raw)
        {
            authMethod = method
        } else {
            authMethod = .oauth
        }
        benchmarkServerURL = defaults.string(forKey: UserDefaults.benchmarkServerURLKey)
            ?? UserDefaults.defaultBenchmarkServerURL
        apiKey = (try? credentialStore.retrieveCredential(for: apiKeyCredentialKey)) ?? ""
        oauthClientID = (try? credentialStore.retrieveCredential(for: oauthIDCredentialKey)) ?? ""
        oauthClientSecret = (try? credentialStore.retrieveCredential(for: oauthSecretCredentialKey)) ?? ""
    }

    @discardableResult
    func clear() -> Bool {
        errorMessage = nil
        do {
            try credentialStore.deleteCredential(for: apiKeyCredentialKey)
            try credentialStore.deleteCredential(for: oauthIDCredentialKey)
            try credentialStore.deleteCredential(for: oauthSecretCredentialKey)
        } catch {
            errorMessage = error.localizedDescription
            return false
        }

        tailnet = ""
        authMethod = .oauth
        apiKey = ""
        oauthClientID = ""
        oauthClientSecret = ""
        benchmarkServerURL = UserDefaults.defaultBenchmarkServerURL
        defaults.removeObject(forKey: tailnetKey)
        defaults.removeObject(forKey: authMethodKey)
        defaults.removeObject(forKey: UserDefaults.benchmarkServerURLKey)
        return true
    }
}

private let tailnetKey = "credential_tailnet"
private let authMethodKey = "credential_auth_method"
private let apiKeyCredentialKey = "tailscale_api_key"
private let oauthIDCredentialKey = "tailscale_oauth_client_id"
private let oauthSecretCredentialKey = "tailscale_oauth_client_secret"
