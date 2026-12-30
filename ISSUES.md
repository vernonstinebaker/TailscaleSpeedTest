# ISSUES.md

Tracked issues discovered during preflight audit and QA polish rounds.

Status values: `open` · `fixed` · `deferred` · `wontfix`

## Preflight Audit (2026-12-30)

| ID | Severity | Status | Area | Summary |
|---|---|---|---|---|
| ISS-001 | High | fixed | Privacy / Signing | `project.xcproj` still contains `"legacy-team-id"` instead of relying solely on `Config/Signing.xcconfig` -> gitignored `Config/Local.xcconfig`. |
| ISS-002 | High | fixed | Versioning | Missing conditional `Inject Git Version` build phase (`CFBundleShortVersionString` = `YYYY.M.D`, `CFBundleVersion` = `YYYYMMDDNN`, `GitCommit` = short hash) and Settings/About display. |
| ISS-003 | High | fixed | Privacy / Code | `BatchBenchmarkRunner` defaults `excludedHostnames` to a personal hostname (`exit-node-1`), and `deployment/deploy-benchmark.sh` embeds a private Gitea URL (`git.example.com`) and username (`vds`). Docs also contain personal node aliases (`exit-node-1`, `exit-node-2`, `exit-node-3`, `exit-node-4`, `exit-node-5`). |
| ISS-004 | High | fixed | Correctness | `ExitNodeImportService.importAndMerge` deletes all existing nodes including `.manual` nodes instead of preserving manual nodes and keeping manual overrides on ID collisions. |
| ISS-005 | High | fixed | Correctness | `BenchmarkConfigView` and `GuidedBatchBenchmarkView` hardcode `"https://benchmark.example.com"` (and `GuidedBatchBenchmarkModel` hardcodes `"benchmark.example.com"`) instead of reading `UserDefaults.benchmarkServerURL` / `configuration.targetStrategy`. |
| ISS-006 | High | fixed | Correctness | `URLSessionBenchmarkRunner` ignores `timeout`, force-unwraps Cloudflare URLs, checks `host.contains("cloudflare.com")` instead of exact host, swallows `CancellationError` into a failed sample, uses wall-clock `Date()` instead of monotonic clock, and allocates full upload buffers in RAM. |
| ISS-007 | High | fixed | Persistence | `SwiftDataResultsStore.deleteRun(id:)` calls `deleteBatch(id: id)` (fails when run ID != batch ID). `ShortcutBatchOrchestrator` and `GuidedBatchBenchmarkModel` save single runs AND/OR fail to save completed batches consistently, causing duplicate/unnamed history rows. |
| ISS-008 | High | fixed | UI / Navigation | `ResultsHistoryView` and `GuidedBatchBenchmarkView` wrap their bodies in redundant nested `NavigationStack`s. |
| ISS-009 | High | fixed | UI / Correctness | `ResultsHistoryView` error alert places `Text(model.error ?? "")` in the actions closure without an OK button or `message:`. |
| ISS-010 | Medium | fixed | UI / Correctness | `SortableSummaryTable` maps `"↓ Range"` to `.node`, `"↓ CV"` to `.download`, and `"Ping CV"` to `.ping`, sorting by the wrong column. Wide 7-column grid also overflows narrow iPhone widths without horizontal scroll. |
| ISS-011 | Medium | fixed | UI / Feature Gap | No UI to add, edit, or delete manual exit nodes despite `PLAN.md` and `README.md` advertising manual fallback. Onboarding cannot be skipped for manual-only use. |
| ISS-012 | Medium | fixed | Settings / Security | `CredentialSettingsModel` persists `tailnet`, `authMethod`, and `benchmarkServerURL` in `didSet` (so Cancel does not discard edits), swallows Keychain errors with `try?`, and checks only `hasPrefix("http")` instead of full URL validation. |
| ISS-013 | Medium | fixed | Validation | `ExitNodeValidation.isValidTailscaleIP` uses `\d{1,3}` without checking octet bounds `0...255` (accepts `999.999.999.999`). |
| ISS-014 | Medium | fixed | Networking | `TailscaleAPIClient` force-unwraps URLs without percent-encoding `tailnet`/`deviceID`. `OAuthTokenProvider` retries `CancellationError` and uses deprecated `Task.sleep(nanoseconds:)`. |
| ISS-015 | Medium | fixed | Correctness | `BenchmarkExporter` omits RFC 4180 CSV quoting and writes locale/raw `Date.description` instead of ISO 8601. |
| ISS-016 | Medium | fixed | Concurrency | `InMemoryCredentialStore` uses `@unchecked Sendable` without synchronization. `KeychainCredentialStore.storeCredential` deletes before adding, risking credential loss on failed write. |
| ISS-017 | Medium | fixed | Benchmark Service | `TailscaleSpeedTestBenchmarkService` `parseSize` lacks bounds validation (negative/huge sizes can crash/OOM) and allocates full payload in RAM per request. |
| ISS-018 | Medium | fixed | Correctness | `ExitNodeListModel.importFromAPI` hardcodes `tailnet: "-"` instead of using `self.tailnet ?? "-"`, and omits `importResultMessage` on the legacy `apiConfig` path. |
| ISS-019 | Medium | fixed | Correctness | `ShortcutBatchOrchestrator` lacks bounds check on `state.currentIndex`, names display names `nodeIPs`, and uses deprecated `URL.host`. |
| ISS-020 | Medium | fixed | Tooling / Standards | Missing `LICENSE` (MIT), `.swiftformat`, `Makefile`, `Assets.xcassets/AppIcon.appiconset/`, `docs/assets/AppIcon-1024.png`, and `DESIGN.md`. `PrivacyInfo.xcprivacy` missing `NSPrivacyAccessedAPICategoryUserDefaults` (`CA92.1`). |
| ISS-021 | Medium | fixed | Tests | `BenchmarkExporterTests` and `AppViewModelTests` still use XCTest instead of Swift Testing. |
| ISS-022 | Medium | fixed | Docs | `docs/SwitchToExitNodeShortcut.md` has a spliced/corrupted markdown section around lines 95-120 and a placeholder GitHub URL (`github.com/example/Deno/vpnspeedtest`). |
| ISS-023 | Low | fixed | UI / Craft | Metrics lack `.monospacedDigit()`, views use soft-deprecated `.autocapitalization`/`.disableAutocorrection`, `NodeListView` auto-dismiss task is uncanceled on message change, and `OnboardingView`/`CredentialSettingsView` duplicate form sections. |
| ISS-024 | Low | fixed | Concurrency / App Intents | `IntentBenchmarkOutput` / `RunBenchmarkIntent` use `nonisolated(unsafe)` unnecessarily and lack parameter validation / `parameterSummary` / `AppShortcutsProvider`. |
| ISS-025 | Low | fixed | Core / Dead Code | `BenchmarkTargetResolver` matches `host.contains(ip)`, falsely excluding `10.0.0.10` when node IP is `10.0.0.1`, and throws `dynamicNotSupported` for invalid fixed URLs. |

## Round 1–2 Simulator QA Findings (2026-12-30)

| ID | Severity | Status | Area | Summary |
|---|---|---|---|---|
| ISS-026 | High | fixed | Demo / Race | `AppDependencies.makeDemoServices()` seeded `InMemoryExitNodeRepository` inside an unstructured `Task`, racing with `RootView.task` and rendering empty state. Fixed via synchronous `initialNodes`/`initialBatches` initializers. |
| ISS-027 | High | fixed | Tests / Isolation | `NavigationUITests` persisted manual node rows into `Documents/exit_nodes.json`, causing subsequent tests to see stale state. Fixed by giving `UI-TESTING` isolated empty in-memory storage. |
| ISS-028 | Medium | fixed | Persistence / Logs | `SwiftDataResultsStore.init()` emitted CoreData `errno 2` logs on fresh install when `Library/Application Support` did not exist yet. Fixed by creating the directory first. |
| ISS-029 | High | fixed | Charts | `RunDetailView` throughput bars used a continuous `Int` x-axis, producing razor-thin needles, clipping `S3`, and dropping the legend. Fixed using categorical `S1`/`S2`/`S3` labels, rounded bars, explicit color scale/legend, monotone area latency chart, and padded y-domain. |
| ISS-030 | High | fixed | Layout | `History` `Historical Summary` 7-column grid clipped `"Avg ↑"` mid-character on iPhone widths. Fixed with responsive compact rows (with range/CV subline, zero clipping) on `.compact` and full 7-column sortable Grid on `.regular` (iPad). |
| ISS-031 | High | fixed | Onboarding | `OnboardingView` pushed `"Skip for Now"` below the fold on iPhone 17 Pro Max. Fixed with tighter header, top-trailing **Skip** toolbar button, and `.borderedProminent` **Get Started** button. |
| ISS-032 | Medium | fixed | Settings | `CredentialSettingsView` used large title, enabled `"Clear Credentials"` when empty, and lacked Copy Version Info. Fixed with `.inline` title, `.confirmationAction` **Save**, disabled Clear when empty, and Copy Version Info button. |
| ISS-033 | Medium | fixed | Visual / CTA | Primary benchmark buttons (`Benchmark All Exit Nodes`, `Benchmark <node>`) looked like plain rows. Upgraded to full-width `.borderedProminent` CTAs. |
| ISS-034 | Medium | fixed | Layout | SwiftUI `Label` inside `List` stretched icon-text spacing in `NodeRow`, `RunHistoryRow`, and `GuidedBatchBenchmarkView`. Replaced with tight `HStack(spacing:)` chips and added both **Copy Name** and **Copy IP** in Guided Benchmark. |
| ISS-035 | Medium | fixed | Contrast / A11y | Light-mode `.teal`/`.green`/`.orange` lacked WCAG AA contrast on white. Added adaptive Light/Dark `UIColor` tokens in `AppTheme` (`#0F766E`/`#2DD4BF`, `#0369A1`/`#38BDF8`, `#047857`/`#34D399`, `#B45309`/`#FBBF24`). Separated `History` sections cleanly and hid floating tab bar inside `RunDetailView`. |

## Round 3 Simulator QA Findings (2026-12-30)

| ID | Severity | Status | Area | Summary |
|---|---|---|---|---|
| ISS-036 | Medium | fixed | Charts | `Latency by Sample` `AreaMark` filled down to `y=0`, bleeding tint behind the `S1`/`S2`/`S3` x-axis labels. Fixed with `yStart: latencyDomain.lowerBound`, `yEnd:`, and vertical gradient fading to clear. |
| ISS-037 | Medium | fixed | Contrast | White button label on Dark-mode `#2DD4BF` primary CTAs had low contrast (~1.8:1). Added `AppTheme.onAccent` (`#FFFFFF` Light / `#042F2E` Dark, 10.8:1 contrast). |
| ISS-038 | Low | fixed | Contrast | `Historical Summary` compact range/CV subline used `.tertiary` which was dim in Dark mode. Upgraded to `.secondary`. |

## Round 4 iPad Simulator QA Findings (2026-12-30)

| ID | Severity | Status | Area | Summary |
|---|---|---|---|---|
| ISS-039 | Medium | fixed | iPad Layout | Default iPadOS modal `.sheet` height clipped the `About` section in Settings and the auth fields/`Get Started` button in Onboarding. Applied `.presentationSizing(.page)` on both sheets. |
| ISS-040 | Low | fixed | UI Tests | iPadOS 27 places the floating top pill tab bar outside `app.tabBars`, failing `NavigationUITests` tab lookups. Added `tabButton(_:in:)` fallback to `app.buttons[title].firstMatch`. |
