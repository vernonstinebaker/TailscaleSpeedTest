import SwiftUI
import TailscaleSpeedTestCore

struct OnboardingView: View {
    @State private var model = CredentialSettingsModel()
    @State private var savedSuccessfully = false
    @Environment(\.dismiss)
    private var dismiss
    @Environment(\.accessibilityReduceMotion)
    private var reduceMotion

    let onSave: (CredentialSettingsModel) -> Void
    let onSkip: () -> Void

    init(
        onSave: @escaping (CredentialSettingsModel) -> Void,
        onSkip: @escaping () -> Void = {}
    ) {
        self.onSave = onSave
        self.onSkip = onSkip
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    VStack(spacing: 8) {
                        Image(systemName: "speedometer")
                            .font(.system(size: 40))
                            .foregroundStyle(AppTheme.accent)
                            .accessibilityHidden(true)
                        Text("Tailscale Speed Test")
                            .font(.title2.bold())
                        Text("Connect Tailscale API credentials to import nodes, or skip to add nodes manually.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 2)
                }
                .listRowBackground(Color.clear)

                CredentialFormSections(model: model)

                Section {
                    Button {
                        guard model.save() else { return }
                        onSave(model)
                        savedSuccessfully = true
                        Task {
                            try? await Task.sleep(for: .seconds(0.6))
                            dismiss()
                        }
                    } label: {
                        Text("Get Started")
                            .font(.headline)
                            .foregroundStyle(model.isConfigured ? AppTheme.onAccent : Color.secondary)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 4)
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(!model.isConfigured)
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets(top: 4, leading: 0, bottom: 4, trailing: 0))
                }
            }
            .navigationTitle("Welcome")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Skip") {
                        onSkip()
                        dismiss()
                    }
                }
            }
            .alert(
                "Unable to Save Credentials",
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
                    ZStack {
                        Color.black.opacity(0.25)
                            .ignoresSafeArea()
                        VStack(spacing: 12) {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.system(size: 48))
                                .foregroundStyle(AppTheme.upload)
                            Text("Credentials Saved")
                                .font(.headline)
                        }
                        .padding(24)
                        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
                    }
                    .transition(reduceMotion ? .identity : .opacity)
                }
            }
            .animation(reduceMotion ? nil : .easeInOut(duration: 0.2), value: savedSuccessfully)
        }
    }
}
