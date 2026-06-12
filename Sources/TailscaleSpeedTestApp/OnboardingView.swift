import SwiftUI
import TailscaleSpeedTestCore

struct OnboardingView: View {
    @State private var model = CredentialSettingsModel()
    @State private var savedSuccessfully = false
    let onSave: (CredentialSettingsModel) -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    VStack(spacing: 12) {
                        Image(systemName: "network")
                            .font(.system(size: 56))
                            .foregroundStyle(.blue)
                        Text("Tailscale Speed Test")
                            .font(.title2.bold())
                        Text("Compare exit node performance on your tailnet. Enter your Tailscale API credentials to get started.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                }
                .listRowBackground(Color.clear)

                Section("Tailscale Network") {
                    TextField("Tailnet name", text: $model.tailnet)
                        .autocapitalization(.none)
                        .disableAutocorrection(true)
                }

                Section("Benchmark Target") {
                    TextField("Server URL", text: $model.benchmarkServerURL)
                        .autocapitalization(.none)
                        .disableAutocorrection(true)
                        .keyboardType(.URL)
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
                            .autocapitalization(.none)
                            .disableAutocorrection(true)
                    case .oauth:
                        SecureField("Client ID", text: $model.oauthClientID)
                            .autocapitalization(.none)
                            .disableAutocorrection(true)
                        SecureField("Client Secret", text: $model.oauthClientSecret)
                            .autocapitalization(.none)
                            .disableAutocorrection(true)
                    }
                }

                Section {
                    Button {
                        model.save()
                        onSave(model)
                        savedSuccessfully = true
                        Task {
                            try? await Task.sleep(for: .seconds(0.8))
                            dismiss()
                        }
                    } label: {
                        Text("Get Started")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                    }
                    .disabled(!model.isConfigured)
                }
            }
            .navigationTitle("Welcome")
            .navigationBarTitleDisplayMode(.inline)
            .interactiveDismissDisabled()
            .overlay {
                if savedSuccessfully {
                    savedOverlay
                        .transition(.opacity.animation(.easeInOut(duration: 0.2)))
                }
            }
        }
    }

    private var savedOverlay: some View {
        ZStack {
            Color.black.opacity(0.3)
                .ignoresSafeArea()
            VStack(spacing: 12) {
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 48))
                    .foregroundStyle(.green)
                Text("Credentials Saved")
                    .font(.headline)
                    .foregroundStyle(.white)
            }
            .padding(24)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16))
        }
    }
}
