import SwiftUI
import TailscaleSpeedTestCore

struct ManualExitNodeSheet: View {
    let existingNode: ExitNode?
    let onSave: (ExitNode) async throws -> Void

    @Environment(\.dismiss)
    private var dismiss

    @State private var displayName: String
    @State private var identifier: String
    @State private var tailscaleIP: String
    @State private var region: String
    @State private var note: String
    @State private var isExitNode: Bool
    @State private var isSubnetRouter: Bool
    @State private var errorMessage: String?
    @State private var isSaving = false

    init(existingNode: ExitNode? = nil, onSave: @escaping (ExitNode) async throws -> Void) {
        self.existingNode = existingNode
        self.onSave = onSave
        _displayName = State(initialValue: existingNode?.displayName ?? "")
        _identifier = State(initialValue: existingNode?.id.rawValue ?? "")
        _tailscaleIP = State(initialValue: existingNode?.tailscaleIP ?? "")
        _region = State(initialValue: existingNode?.region ?? "")
        _note = State(initialValue: existingNode?.note ?? "")
        _isExitNode = State(initialValue: existingNode?.capability.isExitNode ?? true)
        _isSubnetRouter = State(initialValue: existingNode?.capability.isSubnetRouter ?? false)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Node Identity") {
                    TextField("Display Name", text: $displayName)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    TextField("Node Identifier", text: $identifier)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .disabled(existingNode != nil)
                    TextField("Tailscale IP (optional)", text: $tailscaleIP)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .keyboardType(.numbersAndPunctuation)
                }

                Section("Metadata") {
                    TextField("Region (optional)", text: $region)
                    TextField("Note (optional)", text: $note)
                }

                Section("Capabilities") {
                    Toggle("Exit Node", isOn: $isExitNode)
                    Toggle("Subnet Router", isOn: $isSubnetRouter)
                }

                if let errorMessage {
                    Section {
                        Text(errorMessage)
                            .foregroundStyle(AppTheme.failure)
                            .font(.subheadline)
                    }
                }
            }
            .navigationTitle(existingNode == nil ? "Add Exit Node" : "Edit Exit Node")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        Task { await save() }
                    }
                    .disabled(
                        isSaving || displayName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ||
                            identifier.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                    )
                }
            }
        }
    }

    private func save() async {
        isSaving = true
        errorMessage = nil

        let trimmedName = displayName.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedID = identifier.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedIP = tailscaleIP.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedRegion = region.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedNote = note.trimmingCharacters(in: .whitespacesAndNewlines)
        let now = Date()

        let node = ExitNode(
            id: ExitNodeIdentifier(rawValue: trimmedID),
            displayName: trimmedName,
            tailscaleDeviceName: existingNode?.tailscaleDeviceName,
            tailscaleIP: trimmedIP.isEmpty ? nil : trimmedIP,
            region: trimmedRegion.isEmpty ? nil : trimmedRegion,
            note: trimmedNote.isEmpty ? nil : trimmedNote,
            source: existingNode?.source ?? .manual,
            capability: ExitNodeCapability(isExitNode: isExitNode, isSubnetRouter: isSubnetRouter),
            createdAt: existingNode?.createdAt ?? now,
            updatedAt: now
        )

        do {
            try await onSave(node)
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
        isSaving = false
    }
}
