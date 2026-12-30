import SwiftUI
import TailscaleSpeedTestCore

private enum SummarySortColumn {
    case node
    case download
    case range
    case downloadCV
    case upload
    case ping
    case pingCV
}

struct SortableSummaryTable: View {
    let aggregate: BenchmarkBatchAggregate
    let nodeNames: [String: String]

    @Environment(\.horizontalSizeClass)
    private var horizontalSizeClass

    @State private var sortColumn: SummarySortColumn = .download
    @State private var sortDirection: SortDirection = .descending

    private var sortedStats: [BenchmarkBatchAggregate.NodeStats] {
        aggregate.nodeStats.sorted {
            let comparison: Bool = switch sortColumn {
            case .node:
                displayName(for: $0.nodeID) < displayName(for: $1.nodeID)
            case .download:
                $0.averageDownloadMbps < $1.averageDownloadMbps
            case .range:
                ($0.maxDownloadMbps - $0.minDownloadMbps) < ($1.maxDownloadMbps - $1.minDownloadMbps)
            case .downloadCV:
                $0.downloadCV < $1.downloadCV
            case .upload:
                $0.averageUploadMbps < $1.averageUploadMbps
            case .ping:
                $0.averageLatencyMs < $1.averageLatencyMs
            case .pingCV:
                $0.latencyCV < $1.latencyCV
            }
            return sortDirection == .ascending ? comparison : !comparison
        }
    }

    var body: some View {
        if horizontalSizeClass == .regular {
            wideGrid
        } else {
            compactRows
        }
    }

    private var compactRows: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 12) {
                sortableHeader("Node", column: .node)
                Spacer()
                sortableHeader("↓", column: .download)
                    .frame(minWidth: 46, alignment: .trailing)
                sortableHeader("↑", column: .upload)
                    .frame(minWidth: 46, alignment: .trailing)
                sortableHeader("Ping", column: .ping)
                    .frame(minWidth: 46, alignment: .trailing)
            }
            .foregroundStyle(.secondary)

            ForEach(sortedStats, id: \.nodeID) { stats in
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 12) {
                        Text(displayName(for: stats.nodeID))
                            .font(.subheadline.monospaced().weight(.semibold))
                            .lineLimit(1)
                            .truncationMode(.middle)
                        Spacer()
                        Text(String(format: "%.1f", stats.averageDownloadMbps))
                            .font(.subheadline.monospacedDigit().weight(.medium))
                            .foregroundStyle(AppTheme.download)
                            .frame(minWidth: 46, alignment: .trailing)
                        Text(String(format: "%.1f", stats.averageUploadMbps))
                            .font(.subheadline.monospacedDigit().weight(.medium))
                            .foregroundStyle(AppTheme.upload)
                            .frame(minWidth: 46, alignment: .trailing)
                        Text(String(format: "%.0fms", stats.averageLatencyMs))
                            .font(.subheadline.monospacedDigit().weight(.medium))
                            .foregroundStyle(AppTheme.latency)
                            .frame(minWidth: 46, alignment: .trailing)
                    }
                    HStack(spacing: 10) {
                        Text("Range \(Int(stats.minDownloadMbps))–\(Int(stats.maxDownloadMbps)) Mbps")
                        Text(String(format: "↓ CV %.0f%%", stats.downloadCV))
                        Text(String(format: "Ping CV %.0f%%", stats.latencyCV))
                    }
                    .font(.caption2.monospacedDigit())
                    .foregroundStyle(.secondary)
                }
                if stats.nodeID != sortedStats.last?.nodeID {
                    Divider()
                }
            }
        }
        .padding(.vertical, 2)
    }

    private var wideGrid: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            Grid(alignment: .leading, horizontalSpacing: 18, verticalSpacing: 8) {
                GridRow {
                    sortableHeader("Node", column: .node)
                    sortableHeader("Avg ↓", column: .download)
                    sortableHeader("↓ Range", column: .range)
                    sortableHeader("↓ CV", column: .downloadCV)
                    sortableHeader("Avg ↑", column: .upload)
                    sortableHeader("Avg Ping", column: .ping)
                    sortableHeader("Ping CV", column: .pingCV)
                }
                .foregroundStyle(.secondary)

                Divider()

                ForEach(sortedStats, id: \.nodeID) { stats in
                    GridRow {
                        Text(displayName(for: stats.nodeID))
                            .font(.subheadline.monospaced())
                        Text(String(format: "%.1f", stats.averageDownloadMbps))
                            .font(.subheadline.monospacedDigit())
                            .foregroundStyle(AppTheme.download)
                        Text("\(Int(stats.minDownloadMbps))–\(Int(stats.maxDownloadMbps))")
                            .font(.subheadline.monospacedDigit())
                        Text(String(format: "%.0f%%", stats.downloadCV))
                            .font(.subheadline.monospacedDigit())
                        Text(String(format: "%.1f", stats.averageUploadMbps))
                            .font(.subheadline.monospacedDigit())
                            .foregroundStyle(AppTheme.upload)
                        Text(String(format: "%.0f ms", stats.averageLatencyMs))
                            .font(.subheadline.monospacedDigit())
                            .foregroundStyle(AppTheme.latency)
                        Text(String(format: "%.0f%%", stats.latencyCV))
                            .font(.subheadline.monospacedDigit())
                    }
                }
            }
            .padding(.vertical, 4)
        }
    }

    private func displayName(for nodeID: ExitNodeIdentifier) -> String {
        nodeNames[nodeID.rawValue] ?? nodeID.rawValue
    }

    private func sortableHeader(_ title: String, column: SummarySortColumn) -> some View {
        Button {
            if sortColumn == column {
                sortDirection.toggle()
            } else {
                sortColumn = column
                sortDirection = column == .node || column == .ping ? .ascending : .descending
            }
        } label: {
            HStack(spacing: 3) {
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
}
