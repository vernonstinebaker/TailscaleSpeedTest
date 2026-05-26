import SwiftUI
import TailscaleSpeedTestCore

struct NodeListView: View {
    @State private var model: ExitNodeListModel
    private let runner: BenchmarkRunner
    private let store: ResultsStore

    init(model: ExitNodeListModel, runner: BenchmarkRunner, store: ResultsStore) {
        _model = State(initialValue: model)
        self.runner = runner
        self.store = store
    }

    var body: some View {
        ZStack {
            List {
                if model.nodes.isEmpty {
                    ContentUnavailableView(
                        "No Exit Nodes",
                        systemImage: "network.slash",
                        description: Text("Import from the Tailscale API to see your devices.")
                    )
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
                } else {
                    ForEach(model.nodes) { node in
                        NavigationLink(value: node) {
                            NodeRow(node: node)
                        }
                    }
                }
            }
            .refreshable {
                await model.importFromAPI()
            }

            if model.isLoading {
                VStack(spacing: 12) {
                    ProgressView()
                    Text("Loading nodes...")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Color(.systemBackground))
            }
        }
        .navigationTitle("Exit Nodes")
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
}
