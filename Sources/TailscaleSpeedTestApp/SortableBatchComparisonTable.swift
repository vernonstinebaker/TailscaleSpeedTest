import SwiftUI
import TailscaleSpeedTestCore

enum SortColumn: String, CaseIterable {
    case node, download, upload, ping
}

enum SortDirection {
    case ascending, descending

    mutating func toggle() {
        self = (self == .ascending) ? .descending : .ascending
    }
}

struct SortableBatchComparisonTable: View {
    let batch: BenchmarkBatch
    @State private var sortColumn: SortColumn = .download
    @State private var sortDirection: SortDirection = .descending

    private var sortedRuns: [BenchmarkRun] {
        batch.runs.sorted {
            let comparison: Bool = switch sortColumn {
            case .node:
                batch.displayName(for: $0.exitNodeID) < batch.displayName(for: $1.exitNodeID)
            case .download:
                ($0.aggregate.averageDownloadMbps ?? 0) < ($1.aggregate.averageDownloadMbps ?? 0)
            case .upload:
                ($0.aggregate.averageUploadMbps ?? 0) < ($1.aggregate.averageUploadMbps ?? 0)
            case .ping:
                ($0.aggregate.averageLatencyMs ?? 0) < ($1.aggregate.averageLatencyMs ?? 0)
            }
            return sortDirection == .ascending ? comparison : !comparison
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(batch.createdAt, style: .date)
                .font(.caption)
                .foregroundStyle(.secondary)

            ScrollView(.horizontal, showsIndicators: true) {
                Grid(alignment: .leading, horizontalSpacing: 16, verticalSpacing: 8) {
                    GridRow {
                        sortableHeader("Node", column: .node)
                        sortableHeader("↓ Mbps", column: .download)
                        sortableHeader("↑ Mbps", column: .upload)
                        sortableHeader("Ping", column: .ping)
                    }
                    .foregroundStyle(.secondary)

                    Divider()

                    ForEach(sortedRuns, id: \.exitNodeID) { run in
                        let agg = run.aggregate
                        GridRow {
                            Text(batch.displayName(for: run.exitNodeID))
                                .font(.subheadline.monospaced())
                            Text(formatMetric(agg.averageDownloadMbps))
                                .font(.subheadline.monospacedDigit())
                                .foregroundStyle(AppTheme.download)
                            Text(formatMetric(agg.averageUploadMbps))
                                .font(.subheadline.monospacedDigit())
                                .foregroundStyle(AppTheme.upload)
                            Text(formatMetric(agg.averageLatencyMs, suffix: " ms"))
                                .font(.subheadline.monospacedDigit())
                                .foregroundStyle(AppTheme.latency)
                        }
                    }
                }
                .padding(.vertical, 2)
            }
        }
    }

    private func sortableHeader(_ title: String, column: SortColumn) -> some View {
        Button {
            if sortColumn == column {
                sortDirection.toggle()
            } else {
                sortColumn = column
                sortDirection = column == .node || column == .ping ? .ascending : .descending
            }
        } label: {
            HStack(spacing: 4) {
                Text(title).font(.caption.bold())
                if sortColumn == column {
                    Image(systemName: sortDirection == .ascending ? "chevron.up" : "chevron.down")
                        .font(.caption2)
                }
            }
        }
        .buttonStyle(.plain)
        .accessibilityValue(
            sortColumn == column
                ? (sortDirection == .ascending ? "sorted ascending" : "sorted descending")
                : "not sorted"
        )
    }

    private func formatMetric(_ value: Double?, suffix: String = "") -> String {
        guard let value else { return "—" }
        return String(format: "%.2f%@", value, suffix)
    }
}
