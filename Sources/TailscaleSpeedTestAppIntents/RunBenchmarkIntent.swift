import AppIntents
import Foundation
import TailscaleSpeedTestCore

struct RunBenchmarkIntent: AppIntent {
    static let title: LocalizedStringResource = "Run Benchmark"
    static let description = IntentDescription(
        "Runs a speed benchmark through the selected Tailscale exit node against the configured target."
    )

    static var parameterSummary: some ParameterSummary {
        Summary("Benchmark \(\.$exitNodeIdentifier) with \(\.$sampleCount) samples") {
            \.$timeout
        }
    }

    @Parameter(title: "Exit Node Identifier")
    var exitNodeIdentifier: String

    @Parameter(title: "Sample Count", default: 3, inclusiveRange: (1, 10))
    var sampleCount: Int

    @Parameter(title: "Timeout (seconds)", default: 30, inclusiveRange: (5, 120))
    var timeout: Double

    func perform() async throws -> some IntentResult & ReturnsValue<IntentBenchmarkOutput> {
        let trimmed = exitNodeIdentifier.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            throw $exitNodeIdentifier.needsValueError("Provide an exit node identifier or display name.")
        }
        let deps = IntentDependencies.current
        let useCase = RunBenchmarkUseCase(
            repository: deps.repository,
            runner: deps.runner,
            store: deps.store
        )
        let run = try await useCase.execute(
            exitNodeIdentifier: trimmed,
            sampleCount: max(sampleCount, 1),
            timeout: max(timeout, 5)
        )
        return .result(value: IntentBenchmarkOutput(from: run))
    }
}

struct TailscaleSpeedTestShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: RunBenchmarkIntent(),
            phrases: [
                "Run benchmark in \(.applicationName)",
                "Benchmark exit node with \(.applicationName)"
            ],
            shortTitle: "Run Benchmark",
            systemImageName: "speedometer"
        )
    }
}
