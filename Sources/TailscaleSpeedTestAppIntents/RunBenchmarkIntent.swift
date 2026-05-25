import AppIntents

struct RunBenchmarkIntent: AppIntent {
    static var title: LocalizedStringResource = "Run Benchmark"
    static var description = IntentDescription("Runs a benchmark in the app for a selected exit node.")

    @Parameter(title: "Exit Node Identifier")
    var exitNodeIdentifier: String

    func perform() async throws -> some IntentResult & ReturnsValue<String> {
        .result(value: exitNodeIdentifier)
    }
}
