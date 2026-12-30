import SwiftUI
import TailscaleSpeedTestCore

struct NodeListView: View {
    @State private var model: ExitNodeListModel
    @State private var searchText = ""
    @State private var showingAddSheet = false
    @State private var nodeToEdit: ExitNode?
    @State private var nodePendingDeletion: ExitNode?
    @Environment(\.accessibilityReduceMotion)
    private var reduceMotion

    private let onOpenSettings: () -> Void

    init(model: ExitNodeListModel, onOpenSettings: @escaping () -> Void = {}) {
        _model = State(initialValue: model)
        self.onOpenSettings = onOpenSettings
    }

    private var filteredNodes: [ExitNode] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return model.nodes }
        return model.nodes.filter { node in
            node.displayName.localizedCaseInsensitiveContains(query) ||
                node.id.rawValue.localizedCaseInsensitiveContains(query) ||
                (node.tailscaleIP?.localizedCaseInsensitiveContains(query) ?? false) ||
                (node.region?.localizedCaseInsensitiveContains(query) ?? false)
        }
    }

    var body: some View {
        ZStack {
            List {
                if !filteredNodes.isEmpty {
                    ForEach(filteredNodes) { node in
                        NavigationLink(value: node) {
                            NodeRow(node: node)
                        }
                        .accessibilityIdentifier("node-row-\(node.displayName)")
                        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                            Button(role: .destructive) {
                                nodePendingDeletion = node
                            } label: {
                                Label("Delete", systemImage: "trash")
                            }
                            Button {
                                nodeToEdit = node
                            } label: {
                                Label("Edit", systemImage: "pencil")
                            }
                            .tint(AppTheme.accent)
                        }
                    }
                }
            }
            .searchable(text: $searchText, prompt: "Search exit nodes")
            .refreshable {
                await model.importFromAPI()
            }
            .overlay {
                if model.nodes.isEmpty, !model.isLoading {
                    ContentUnavailableView {
                        Label("No Exit Nodes", systemImage: "network.slash")
                    } description: {
                        Text("Import devices from the Tailscale API or add an exit node manually.")
                    } actions: {
                        Button("Add Manual Node") {
                            showingAddSheet = true
                        }
                        .buttonStyle(.borderedProminent)
                        Button("Configure API") {
                            onOpenSettings()
                        }
                        .buttonStyle(.bordered)
                    }
                } else if filteredNodes.isEmpty, !model.isLoading {
                    ContentUnavailableView.search(text: searchText)
                }
            }

            if model.isLoading, model.nodes.isEmpty {
                VStack(spacing: 12) {
                    ProgressView()
                    Text("Loading nodes...")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Color(.systemGroupedBackground))
            }
        }
        .navigationTitle("Exit Nodes")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showingAddSheet = true
                } label: {
                    Image(systemName: "plus")
                }
                .accessibilityLabel("Add Exit Node")
                .accessibilityIdentifier("add-node-button")
            }
        }
        .sheet(isPresented: $showingAddSheet) {
            ManualExitNodeSheet { newNode in
                try await model.addManualNode(newNode)
            }
        }
        .sheet(item: $nodeToEdit) { node in
            ManualExitNodeSheet(existingNode: node) { updatedNode in
                try await model.updateManualNode(updatedNode)
            }
        }
        .confirmationDialog(
            "Delete Exit Node?",
            isPresented: Binding(
                get: { nodePendingDeletion != nil },
                set: { if !$0 { nodePendingDeletion = nil } }
            ),
            presenting: nodePendingDeletion
        ) { node in
            Button("Delete \(node.displayName)", role: .destructive) {
                Task { await model.deleteNode(id: node.id) }
            }
        } message: { node in
            Text("Removes \(node.displayName) from your node list.")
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
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.2), value: model.error)
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.2), value: model.importResultMessage)
        .task(id: model.importResultMessage) {
            guard model.importResultMessage != nil else { return }
            do {
                try await Task.sleep(for: .seconds(4))
                withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.2)) {
                    model.importResultMessage = nil
                }
            } catch {
                // Task cancelled when a newer banner message replaced this one.
            }
        }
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
                    .foregroundStyle(.white.opacity(0.8))
            }
            .accessibilityLabel("Dismiss error")
        }
        .padding(12)
        .background(AppTheme.failure, in: RoundedRectangle(cornerRadius: 12))
        .padding(.horizontal)
        .padding(.top, 8)
        .transition(reduceMotion ? .opacity : .move(edge: .top).combined(with: .opacity))
    }

    private func importBanner(_ message: String) -> some View {
        let isSuccess = message.hasPrefix("Imported")
        return HStack(spacing: 8) {
            Image(systemName: isSuccess ? "checkmark.circle.fill" : "exclamationmark.circle.fill")
                .foregroundStyle(isSuccess ? AppTheme.upload : AppTheme.latency)
            Text(message)
                .font(.subheadline)
            Spacer()
            Button {
                model.importResultMessage = nil
            } label: {
                Image(systemName: "xmark.circle.fill")
                    .foregroundStyle(.secondary)
            }
            .accessibilityLabel("Dismiss message")
        }
        .padding(12)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
        .padding(.horizontal)
        .padding(.bottom, 8)
        .transition(reduceMotion ? .opacity : .move(edge: .bottom).combined(with: .opacity))
    }
}

private struct NodeRow: View {
    let node: ExitNode

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Text(node.displayName)
                    .font(.headline)
                Spacer()
                Text(node.source == .manual ? "Manual" : "API")
                    .font(.caption2.weight(.semibold))
                    .padding(.horizontal, 7)
                    .padding(.vertical, 2)
                    .background(
                        (node.source == .manual ? AppTheme.latency : AppTheme.accent).opacity(0.14),
                        in: Capsule()
                    )
                    .foregroundStyle(node.source == .manual ? AppTheme.latency : AppTheme.accent)
            }

            HStack(spacing: 10) {
                if let ip = node.tailscaleIP {
                    Text(ip)
                        .font(.caption.monospaced())
                        .foregroundStyle(.secondary)
                }
                Text(node.id.rawValue)
                    .font(.caption.monospaced())
                    .foregroundStyle(.tertiary)
                    .lineLimit(1)
                    .truncationMode(.middle)
            }

            if node.capability.isExitNode || node.capability.isSubnetRouter || node.region != nil {
                HStack(spacing: 10) {
                    if node.capability.isExitNode {
                        badgeItem("Exit", systemImage: "arrow.up.right.circle", color: AppTheme.accent)
                    }
                    if node.capability.isSubnetRouter {
                        badgeItem("Subnet", systemImage: "square.split.diagonal", color: AppTheme.download)
                    }
                    if let region = node.region, !region.isEmpty {
                        badgeItem(region, systemImage: "globe", color: .secondary)
                    }
                }
            }
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .combine)
    }

    private func badgeItem(_ title: String, systemImage: String, color: Color) -> some View {
        HStack(spacing: 3) {
            Image(systemName: systemImage)
            Text(title)
        }
        .font(.caption2.weight(.medium))
        .foregroundStyle(color)
    }
}
