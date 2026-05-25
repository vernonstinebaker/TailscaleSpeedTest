import AppIntents
import Foundation
import TailscaleSpeedTestCore

struct RunBenchmarkIntent: AppIntent {
    nonisolated(unsafe) static var title: LocalizedStringResource = "Run Benchmark"
    nonisolated(unsafe) static var description = IntentDescription(
        "Runs a speed benchmark through the selected Tailscale exit node against a fixed external target."
    )

    @Parameter(title: "Exit Node Identifier")
    var exitNodeIdentifier: String

    @Parameter(title: "Sample Count", default: 3)
    var sampleCount: Int

    @Parameter(title: "Timeout (seconds)", default: 30)
    var timeout: Double

    func perform() async throws -> some IntentResult & ReturnsValue<IntentBenchmarkOutput> {
        let deps = IntentDependencies.current
        let useCase = RunBenchmarkUseCase(
            repository: deps.repository,
            runner: deps.runner,
            store: deps.store
        )
        let run = try await useCase.execute(
            exitNodeIdentifier: exitNodeIdentifier,
            sampleCount: sampleCount,
            timeout: timeout
        )
        return .result(value: IntentBenchmarkOutput(from: run))
    }
}
