import SwiftUI
import TailscaleSpeedTestCore
import UIKit

struct CredentialSettingsView: View {
    @State private var model = CredentialSettingsModel()
    @State private var savedSuccessfully = false
    @State private var copiedVersion = false
    @Environment(\.dismiss)
    private var dismiss
    @Environment(\.accessibilityReduceMotion)
    private var reduceMotion

    let onSave: (CredentialSettingsModel) -> Void

    private var hasStoredCredentials: Bool {
        !model.tailnet.isEmpty ||
            !model.apiKey.isEmpty ||
            !model.oauthClientID.isEmpty ||
            !model.oauthClientSecret.isEmpty
    }

    var body: some View {
        NavigationStack {
            Form {
                CredentialFormSections(model: model)

                Section {
                    Button("Clear Credentials", role: .destructive) {
                        if model.clear() {
                            onSave(model)
                        }
                    }
                    .disabled(!hasStoredCredentials)
                }

                Section("About") {
                    LabeledContent("Version") {
                        Text(AppVersionInfo.formattedDisplay)
                            .font(.footnote.monospacedDigit())
                            .foregroundStyle(.secondary)
                            .textSelection(.enabled)
                    }
                    LabeledContent("Privacy") {
                        Text("Credentials stay in Keychain")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                    Button {
                        UIPasteboard.general.string = "TailscaleSpeedTest \(AppVersionInfo.formattedDisplay)"
                        copiedVersion = true
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: copiedVersion ? "checkmark" : "doc.on.doc")
                            Text(copiedVersion ? "Copied Version Info" : "Copy Version Info")
                        }
                    }
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        guard model.save() else { return }
                        onSave(model)
                        savedSuccessfully = true
                        Task {
                            try? await Task.sleep(for: .seconds(0.6))
                            dismiss()
                        }
                    }
                    .disabled(!model.isConfigured)
                }
            }
            .alert(
                "Unable to Update Credentials",
                isPresented: Binding(
                    get: { model.errorMessage != nil },
                    set: { if !$0 { model.errorMessage = nil } }
                )
            ) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(model.errorMessage ?? "")
            }
            .overlay {
                if savedSuccessfully {
                    savedOverlay
                        .transition(reduceMotion ? .identity : .opacity)
                }
            }
            .animation(reduceMotion ? nil : .easeInOut(duration: 0.2), value: savedSuccessfully)
        }
    }

    private var savedOverlay: some View {
        ZStack {
            Color.black.opacity(0.25)
                .ignoresSafeArea()
            VStack(spacing: 12) {
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 48))
                    .foregroundStyle(AppTheme.upload)
                Text("Settings Saved")
                    .font(.headline)
            }
            .padding(24)
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
        }
    }
}
