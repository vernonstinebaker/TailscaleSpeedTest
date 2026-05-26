import Foundation
import TailscaleSpeedTestCore

@MainActor
@Observable
final class CredentialSettingsModel {
    enum AuthMethod: String, CaseIterable {
        case apiKey = "API Key"
        case oauth = "OAuth (Client Credentials)"
    }

    var tailnet: String {
        didSet { UserDefaults.standard.set(tailnet, forKey: tailnetKey) }
    }

    var authMethod: AuthMethod {
        didSet { UserDefaults.standard.set(authMethod.rawValue, forKey: authMethodKey) }
    }

    var benchmarkServerURL: String {
        didSet { UserDefaults.benchmarkServerURL = benchmarkServerURL }
    }

    var apiKey: String = ""
    var oauthClientID: String = ""
    var oauthClientSecret: String = ""

    private let credentialStore: KeychainCredentialStore

    var isConfigured: Bool {
        !tailnet.isEmpty &&
            !benchmarkServerURL.isEmpty &&
            benchmarkServerURL.hasPrefix("http") &&
            (authMethod == .apiKey ? !apiKey.isEmpty : (!oauthClientID.isEmpty && !oauthClientSecret.isEmpty))
    }

    func buildTokenProvider() -> TailscaleTokenProvider? {
        guard isConfigured else { return nil }
        switch authMethod {
        case .apiKey:
            return APIKeyTokenProvider(apiKey: apiKey)
        case .oauth:
            return OAuthTokenProvider(clientID: oauthClientID, clientSecret: oauthClientSecret)
        }
    }

    func save() {
        UserDefaults.standard.set(tailnet, forKey: tailnetKey)
        UserDefaults.standard.set(authMethod.rawValue, forKey: authMethodKey)
        UserDefaults.benchmarkServerURL = benchmarkServerURL
        try? credentialStore.storeCredential(apiKey, for: apiKeyCredentialKey)
        try? credentialStore.storeCredential(oauthClientID, for: oauthIDCredentialKey)
        try? credentialStore.storeCredential(oauthClientSecret, for: oauthSecretCredentialKey)
    }

    func load() {
        tailnet = UserDefaults.standard.string(forKey: tailnetKey) ?? ""
        if let raw = UserDefaults.standard.string(forKey: authMethodKey),
           let method = AuthMethod(rawValue: raw)
        {
            authMethod = method
        } else {
            authMethod = .oauth
        }
        apiKey = (try? credentialStore.retrieveCredential(for: apiKeyCredentialKey)) ?? ""
        oauthClientID = (try? credentialStore.retrieveCredential(for: oauthIDCredentialKey)) ?? ""
        oauthClientSecret = (try? credentialStore.retrieveCredential(for: oauthSecretCredentialKey)) ?? ""
        benchmarkServerURL = UserDefaults.benchmarkServerURL
    }

    func clear() {
        tailnet = ""
        authMethod = .oauth
        apiKey = ""
        oauthClientID = ""
        oauthClientSecret = ""
        benchmarkServerURL = "https://speed.cloudflare.com"
        try? credentialStore.deleteCredential(for: apiKeyCredentialKey)
        try? credentialStore.deleteCredential(for: oauthIDCredentialKey)
        try? credentialStore.deleteCredential(for: oauthSecretCredentialKey)
        UserDefaults.standard.removeObject(forKey: tailnetKey)
        UserDefaults.standard.removeObject(forKey: authMethodKey)
        UserDefaults.standard.removeObject(forKey: "benchmark_server_url")
    }

    init() {
        credentialStore = KeychainCredentialStore()
        tailnet = ""
        authMethod = .oauth
        benchmarkServerURL = "https://speed.cloudflare.com"
        load()
    }
}

private let tailnetKey = "credential_tailnet"
private let authMethodKey = "credential_auth_method"
private let apiKeyCredentialKey = "tailscale_api_key"
private let oauthIDCredentialKey = "tailscale_oauth_client_id"
private let oauthSecretCredentialKey = "tailscale_oauth_client_secret"
