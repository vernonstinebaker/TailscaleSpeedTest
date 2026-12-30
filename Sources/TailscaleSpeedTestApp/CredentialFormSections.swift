import SwiftUI

struct CredentialFormSections: View {
    @Bindable var model: CredentialSettingsModel

    var body: some View {
        Section("Tailscale Network") {
            TextField("Tailnet name", text: $model.tailnet)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
        }

        Section {
            TextField("Server URL", text: $model.benchmarkServerURL)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .keyboardType(.URL)
            if !model.isBenchmarkURLValid {
                Text("Enter a valid http:// or https:// URL including a host.")
                    .font(.caption)
                    .foregroundStyle(AppTheme.failure)
            }
        } header: {
            Text("Benchmark Target")
        } footer: {
            Text("Defaults to Cloudflare Speed Test. Any custom host must serve /ping, /download/{size}, and /upload.")
        }

        Section("Authentication") {
            Picker("Method", selection: $model.authMethod) {
                ForEach(CredentialSettingsModel.AuthMethod.allCases, id: \.self) { method in
                    Text(method.rawValue).tag(method)
                }
            }

            switch model.authMethod {
            case .apiKey:
                SecureField("API Key (tskey-api-...)", text: $model.apiKey)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
            case .oauth:
                SecureField("Client ID", text: $model.oauthClientID)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                SecureField("Client Secret", text: $model.oauthClientSecret)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
            }
        }
    }
}
