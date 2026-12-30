# ISSUES.md

Tracked issues discovered during preflight audit and QA polish rounds.

Status values: `open` · `fixed` · `deferred` · `wontfix`

## Preflight Audit (2026-12-30)

| ID | Severity | Status | Area | Summary |
|---|---|---|---|---|
| ISS-001 | High | open | Privacy / Signing | `project.xcproj` still contains `"legacy-team-id"` instead of relying solely on `Config/Signing.xcconfig` -> gitignored `Config/Local.xcconfig`. |
| ISS-002 | High | open | Versioning | Missing conditional `Inject Git Version` build phase (`CFBundleShortVersionString` = `YYYY.M.D`, `CFBundleVersion` = `YYYYMMDDNN`, `GitCommit` = short hash) and Settings/About display. |
| ISS-003 | High | open | Privacy / Code | `BatchBenchmarkRunner` defaults `excludedHostnames` to a personal hostname (`exit-node-1`), and `deployment/deploy-benchmark.sh` embeds a private Gitea URL (`git.example.com`) and username (`vds`). Docs also contain personal node aliases (`exit-node-1`, `exit-node-2`, `exit-node-3`, `exit-node-4`, `exit-node-5`). |
| ISS-004 | High | open | Correctness | `ExitNodeImportService.importAndMerge` deletes all existing nodes including `.manual` nodes instead of preserving manual nodes and keeping manual overrides on ID collisions. |
| ISS-005 | High | open | Correctness | `BenchmarkConfigView` and `GuidedBatchBenchmarkView` hardcode `"https://benchmark.example.com"` (and `GuidedBatchBenchmarkModel` hardcodes `"benchmark.example.com"`) instead of reading `UserDefaults.benchmarkServerURL` / `configuration.targetStrategy`. |
| ISS-006 | High | open | Correctness | `URLSessionBenchmarkRunner` ignores `timeout`, force-unwraps Cloudflare URLs, checks `host.contains("cloudflare.com")` instead of exact host, swallows `CancellationError` into a failed sample, uses wall-clock `Date()` instead of monotonic clock, and allocates full upload buffers in RAM. |
| ISS-007 | High | open | Persistence | `SwiftDataResultsStore.deleteRun(id:)` calls `deleteBatch(id: id)` (fails when run ID != batch ID). `ShortcutBatchOrchestrator` and `GuidedBatchBenchmarkModel` save single runs AND/OR fail to save completed batches consistently, causing duplicate/unnamed history rows. |
| ISS-008 | High | open | UI / Navigation | `ResultsHistoryView` and `GuidedBatchBenchmarkView` wrap their bodies in redundant nested `NavigationStack`s. |
| ISS-009 | High | open | UI / Correctness | `ResultsHistoryView` error alert places `Text(model.error ?? "")` in the actions closure without an OK button or `message:`. |
| ISS-010 | Medium | open | UI / Correctness | `SortableSummaryTable` maps `"↓ Range"` to `.node`, `"↓ CV"` to `.download`, and `"Ping CV"` to `.ping`, sorting by the wrong column. Wide 7-column grid also overflows narrow iPhone widths without horizontal scroll. |
| ISS-011 | Medium | open | UI / Feature Gap | No UI to add, edit, or delete manual exit nodes despite `PLAN.md` and `README.md` advertising manual fallback. Onboarding cannot be skipped for manual-only use. |
| ISS-012 | Medium | open | Settings / Security | `CredentialSettingsModel` persists `tailnet`, `authMethod`, and `benchmarkServerURL` in `didSet` (so Cancel does not discard edits), swallows Keychain errors with `try?`, and checks only `hasPrefix("http")` instead of full URL validation. |
| ISS-013 | Medium | open | Validation | `ExitNodeValidation.isValidTailscaleIP` uses `\d{1,3}` without checking octet bounds `0...255` (accepts `999.999.999.999`). |
| ISS-014 | Medium | open | Networking | `TailscaleAPIClient` force-unwraps URLs without percent-encoding `tailnet`/`deviceID`. `OAuthTokenProvider` retries `CancellationError` and uses deprecated `Task.sleep(nanoseconds:)`. |
| ISS-015 | Medium | open | Correctness | `BenchmarkExporter` omits RFC 4180 CSV quoting and writes locale/raw `Date.description` instead of ISO 8601. |
| ISS-016 | Medium | open | Concurrency | `InMemoryCredentialStore` uses `@unchecked Sendable` without synchronization. `KeychainCredentialStore.storeCredential` deletes before adding, risking credential loss on failed write. |
| ISS-017 | Medium | open | Benchmark Service | `TailscaleSpeedTestBenchmarkService` `parseSize` lacks bounds validation (negative/huge sizes can crash/OOM) and allocates full payload in RAM per request. |
| ISS-018 | Medium | open | Correctness | `ExitNodeListModel.importFromAPI` hardcodes `tailnet: "-"` instead of using `self.tailnet ?? "-"`, and omits `importResultMessage` on the legacy `apiConfig` path. |
| ISS-019 | Medium | open | Correctness | `ShortcutBatchOrchestrator` lacks bounds check on `state.currentIndex`, names display names `nodeIPs`, and uses deprecated `URL.host`. |
| ISS-020 | Medium | open | Tooling / Standards | Missing `LICENSE` (MIT), `.swiftformat`, `Makefile`, `Assets.xcassets/AppIcon.appiconset/`, `docs/assets/AppIcon-1024.png`, and `DESIGN.md`. `PrivacyInfo.xcprivacy` missing `NSPrivacyAccessedAPICategoryUserDefaults` (`CA92.1`). |
| ISS-021 | Medium | open | Tests | `BenchmarkExporterTests` and `AppViewModelTests` still use XCTest instead of Swift Testing. |
| ISS-022 | Medium | open | Docs | `docs/SwitchToExitNodeShortcut.md` has a spliced/corrupted markdown section around lines 95-120 and a placeholder GitHub URL (`github.com/example/Deno/vpnspeedtest`). |
| ISS-023 | Low | open | UI / Craft | Metrics lack `.monospacedDigit()`, views use soft-deprecated `.autocapitalization`/`.disableAutocorrection`, `NodeListView` auto-dismiss task is uncanceled on message change, and `OnboardingView`/`CredentialSettingsView` duplicate form sections. |
| ISS-024 | Low | open | Concurrency / App Intents | `IntentBenchmarkOutput` / `RunBenchmarkIntent` use `nonisolated(unsafe)` unnecessarily and lack parameter validation / `parameterSummary` / `AppShortcutsProvider`. |
| ISS-025 | Low | open | Core / Dead Code | `BenchmarkTargetResolver` matches `host.contains(ip)`, falsely excluding `10.0.0.10` when node IP is `10.0.0.1`, and throws `dynamicNotSupported` for invalid fixed URLs. |
