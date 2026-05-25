import SwiftUI
import TailscaleSpeedTestCore

struct NodeListView: View {
    @State private var model: ExitNodeListModel

    init(model: ExitNodeListModel) {
        _model = State(initialValue: model)
    }

    var body: some View {
        List {
            if model.isLoading {
                VStack(spacing: 12) {
                    ProgressView()
                    Text("Loading nodes...")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
            } else if model.nodes.isEmpty {
                ContentUnavailableView(
                    "No Exit Nodes",
                    systemImage: "network.slash",
                    description: Text("Add a manual node or import from the Tailscale API.")
                )
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
            } else {
                ForEach(model.nodes) { node in
                    NavigationLink(value: node) {
                        NodeRow(node: node)
                    }
                }
                .onDelete { indexSet in
                    for index in indexSet {
                        let node = model.nodes[index]
                        Task { await model.deleteNode(id: node.id) }
                    }
                }
            }
        }
        .refreshable {
            await model.importFromAPI()
        }
        .navigationTitle("Exit Nodes")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("Import", systemImage: "arrow.down.doc") {
                    model.importResultMessage = nil
                    model.error = nil
                    Task { await model.importFromAPI() }
                }
            }
            ToolbarItem(placement: .status) {
                Menu("Add", systemImage: "plus") {
                    NavigationLink("Manual Node") {
                        AddManualNodeView(model: model)
                    }
                }
            }
        }
        .task {
            await model.loadNodes()
        }
        .overlay(alignment: .top) {
            if let error = model.error {
                errorBanner(error)
            }
        }
        .overlay(alignment: .bottom) {
            if let message = model.importResultMessage {
                importBanner(message)
            }
        }
        .animation(.easeInOut(duration: 0.2), value: model.error)
        .animation(.easeInOut(duration: 0.2), value: model.importResultMessage)
    }

    private func errorBanner(_ message: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(.white)
            Text(message)
                .font(.subheadline)
                .foregroundStyle(.white)
            Spacer()
            Button {
                model.error = nil
            } label: {
                Image(systemName: "xmark.circle.fill")
                    .foregroundStyle(.white.opacity(0.7))
            }
        }
        .padding(12)
        .background(.red, in: RoundedRectangle(cornerRadius: 10))
        .padding(.horizontal)
        .padding(.top, 8)
        .transition(.move(edge: .top).combined(with: .opacity))
        .onTapGesture {
            model.error = nil
        }
    }

    private func importBanner(_ message: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: message.hasPrefix("Imported") ? "checkmark.circle.fill" : "exclamationmark.circle.fill")
                .foregroundStyle(message.hasPrefix("Imported") ? .green : .orange)
            Text(message)
                .font(.subheadline)
            Button {
                model.importResultMessage = nil
            } label: {
                Image(systemName: "xmark.circle.fill")
                    .foregroundStyle(.secondary)
            }
        }
        .padding(12)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 10))
        .padding(.horizontal)
        .padding(.bottom, 8)
        .transition(.move(edge: .bottom).combined(with: .opacity))
        .onAppear {
            Task {
                try? await Task.sleep(for: .seconds(4))
                withAnimation { model.importResultMessage = nil }
            }
        }
    }
}

private struct NodeRow: View {
    let node: ExitNode

    var body: some View {
        VStack(alignment: .leading) {
            Text(node.displayName)
                .font(.headline)
            HStack {
                Text(node.id.rawValue)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                if let ip = node.tailscaleIP {
                    Text(ip)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            HStack {
                sourceLabel(node.source)
                if node.capability.isExitNode {
                    Label("Exit", systemImage: "arrow.up.right.circle")
                        .font(.caption)
                        .foregroundStyle(.green)
                }
                if node.capability.isSubnetRouter {
                    Label("Subnet", systemImage: "square.split.diagonal")
                        .font(.caption)
                        .foregroundStyle(.blue)
                }
            }
        }
        .padding(.vertical, 4)
    }

    @ViewBuilder
    private func sourceLabel(_ source: ExitNodeSource) -> some View {
        switch source {
        case .manual:
            Label("Manual", systemImage: "person")
                .font(.caption)
                .foregroundStyle(.orange)
        case let .imported(provider):
            Label("API (\(provider))", systemImage: "cloud")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }
}

private struct AddManualNodeView: View {
    let model: ExitNodeListModel
    @State private var displayName = ""
    @State private var identifier = ""
    @State private var tailscaleIP = ""
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        Form {
            TextField("Display Name", text: $displayName)
            TextField("Identifier", text: $identifier)
            TextField("Tailscale IP (optional)", text: $tailscaleIP)
            Button("Save") {
                let id = ExitNodeIdentifier(rawValue: identifier)
                let ip = tailscaleIP.isEmpty ? nil : tailscaleIP
                Task {
                    await model.saveManualNode(
                        id: id,
                        displayName: displayName,
                        tailscaleIP: ip
                    )
                    dismiss()
                }
            }
            .disabled(displayName.isEmpty || identifier.isEmpty)
        }
        .navigationTitle("Add Manual Node")
    }
}
