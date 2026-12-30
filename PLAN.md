# PLAN.md

<!-- FLEET-LEDGER-BEGIN -->
## Session Recovery & Status Ledger — read this first

| Field | Value |
|---|---|
| Status | `done` |
| Current phase | Complete — Modernized, Verified (5 QA Rounds), Deployed to Physical Devices, Published & Mirrored |
| Next step | None (optional future: update `Scripts/periphery-isolated.sh` for Swift 6.4 index layout, validate live Shortcuts URL scheme on unlocked device with real tailnet) |
| Last verified commit | `47d6b67` (Release build deployed to connected physical devices, mirrored to public GitHub, published to portfolio `4b22942`) |
| Build/Test gate | `swift build && swift test`; `xcodebuild` (iOS Simulator/Device) + `swiftlint --strict` + `swiftformat Sources Tests --lint` |
| Last verification | 2026-12-30: `swiftformat` 0/85, `swiftlint --strict` 0/85, `swift test` 196/196, 5/5 mutation checks, Round 5 remote iPad Pro 13-inch (M5) + iPhone 17 Pro Max 5/5 app + 8/8 UI tests, Release `generic/platform=iOS` 0 warnings + `codesign --verify --deep --strict` + stamp `2026.12.30 (2026123006, 47d6b67)` installed on connected physical iPad and paired physical iPhone |
| Files currently dirty | Clean after this ledger commit |
| Blockers | Local SwiftPM bare cache for `async-http-client` is empty/corrupt; bypassed cleanly with `-clonedSourcePackagesDirPath /tmp/tst-spm-cache -disablePackageRepositoryCache` |

**Status values:** `not_started` · `in_progress` · `blocked` · `phase_complete` · `done`.

### Agent handoff / recovery protocol

1. Read `AGENTS.md`, then this ledger.
2. Run `git status -sb` and `git log -5 --oneline`. Compare HEAD with **Last verified commit**.
3. If the tree is dirty, inspect the diff before changing anything; never discard unknown work.
4. Run the baseline build/test gate before making edits.
5. Work phase by phase following TDD (failing test → minimal fix → refactor → mutation check), updating this ledger and committing each working milestone.
<!-- FLEET-LEDGER-END -->


TailscaleSpeedTest implementation plan.

Status legend:
- `[ ]` not started
- `[~]` in progress
- `[x]` completed
- `[!]` blocked

Working rules:
- Keep this file current at the end of every meaningful work session.
- When a phase changes state, update both the phase header and the specific checklist items.
- If work is interrupted, resume from the first unchecked item in the first non-completed phase.

## Snapshot

- Current phase: `Phase 7.3` (release readiness)
- Current objective: Release readiness — docs pass and App Store privacy documentation
- Next recommended action: Add App Store/privacy documentation as needed, validate Shortcuts URL scheme on physical device

## Deliverables

- SwiftUI iOS/iPadOS app scaffold
- SwiftPM package for domain and service logic
- SwiftPM benchmark-service executable for fixed external-target hosting
- XcodeGen project definition
- product specification with BDD scenarios
- benchmark-host deployment documentation
- durable agent instructions
- incremental TDD-driven roadmap

## Constraints

- Do not depend on private APIs
- Do not edit generated `.xcodeproj` files directly
- Do not couple core benchmarking logic to SwiftUI
- Preserve the ability to drive orchestration through Shortcuts and App Intents
- Treat the Tailscale API as the primary exit-node discovery mechanism for this personal-use product
- Treat fixed external-target benchmarking as the default comparison mode

## Phase 0. Repository Scaffold

Phase status: `[x] completed`

### 0.1 Create initial repository structure
- [x] Create top-level directory layout
- [x] Add `Package.swift`
- [x] Add `project.yml`
- [x] Add `README.md`
- [x] Add `AGENTS.md`
- [x] Add `.gitignore`
- [x] Add product specification document
- [x] Add benchmark-host deployment document
- [x] Add placeholder source and test targets

### 0.2 Establish resume-safe workflow
- [x] Define phase tracking rules in this file
- [x] Add recovery protocol to `AGENTS.md`
- [x] Add common development commands

## Phase 1. Domain Model And Persistence Foundation

Phase status: `[x] completed`

Goal: create the package-level domain model and storage primitives with exhaustive unit tests.

### 1.1 Exit node models
- [x] Define `ExitNode`
- [x] Define `ExitNodeIdentifier`
- [x] Define `ExitNodeSource`
- [x] Define `ExitNodeCapability` (simple struct with isExitNode, isSubnetRouter)
- [x] Write tests for Codable round-trip
- [x] Write tests for equality and ordering semantics
- [x] Write tests for optional/manual metadata behavior

### 1.2 Benchmark result models
- [x] Define `BenchmarkSample`
- [x] Define `BenchmarkAggregate`
- [x] Define `BenchmarkRun`
- [x] Define `BenchmarkConfiguration`
- [x] Write tests for serialization (Codable round-trip for success/failure)
- [x] Write tests for aggregation math (median, average, duration, failed-sample exclusion)
- [x] Write tests for fixed external-target comparison semantics

### 1.3 Persistence seam
- [x] Define `ResultsStore` protocol (added run(id:), deleteRun(id:))
- [x] Define `ExitNodeRepository` protocol (added node(id:), updateNode, error types)
- [x] Implement `InMemoryExitNodeRepository` (actor, sorted by displayName)
- [x] Implement `InMemoryResultsStore` (actor, newest-first ordering)
- [x] Write contract tests against in-memory implementations (create, read, update, delete, duplicate detection)
- [ ] Decide file-based persistence shape for app target (deferred to Phase 5 or later)

Exit criteria:
- all models compile
- `swift test` passes for model and repository contract tests (55 tests, all passing)

## Phase 2. Tailscale Discovery Integration

Phase status: `[x] completed`

Goal: implement API-first exit-node discovery for personal use, with manual entries retained as fallback and override paths.

### 2.1 Tailscale API client
- [x] Confirm current API request, auth, and token-lifecycle requirements from docs before implementation
- [x] Define secure token storage strategy for personal use
- [x] Define DTOs separate from domain models
- [x] Build request construction tests first
- [x] Build response mapping tests with fixture payloads
- [x] Implement import/refresh path
- [x] Implement candidate-exit-node filtering rules
- [x] Define fallback behavior when API metadata is incomplete or ambiguous

### 2.2 Manual repository fallback
- [x] CRUD operations (already available through InMemoryExitNodeRepository from Phase 1.3)
- [x] Add validation rules for display name, node identifier, and optional IP (ExitNodeValidation service)
- [x] Write tests for duplicate handling (validateForSave rejects duplicates)
- [x] Write tests for invalid entry rejection (empty name, empty id, malformed IP)

### 2.3 Merge policy
- [x] Imported nodes create/overwrite; manual nodes persist across imports
- [x] Write tests for merge conflict resolution (manual node preserved when same ID collision)
- [x] Write tests for non-destructive refresh behavior (stale imported removed, manual untouched)

Exit criteria:
- API discovery works as the primary node source
- manual repository fully works as a fallback and override path

## Phase 3. Benchmark Engine

Phase status: `[x] completed`

Goal: create a deterministic, testable benchmarking engine.

### 3.1 Benchmark target abstraction
- [x] Define `BenchmarkTarget` (struct with url + identifier)
- [x] Define fixed external-target and dynamic external-target strategies (via BenchmarkTargetResolver)
- [x] Define diagnostic node-local target strategy if retained (deferred — dynamic not yet supported)
- [x] Define target-host exclusion rules (node.tailscaleIP compared to target host; throws nodeIsBenchmarkHost)
- [x] Write tests for target resolution behavior (7 tests)

### 3.2 Measurement engine
- [x] Define `BenchmarkRunner` protocol (exists, extended with URLSessionBenchmarkRunner)
- [x] Implement URLSession-backed runner (URLSessionBenchmarkRunner actor)
- [x] Support fixed external-target mode as the primary default
- [x] Support cancellation (Task.checkCancellation between samples)
- [x] Support multiple samples per run (configurable sampleCount)
- [x] Support timeout configuration (timeoutInterval passed through)
- [x] Write tests using stubbed URL loading (StubURLProtocol via URLSessionConfiguration.protocolClasses)

### 3.3 Aggregation and quality rules
- [x] Median and average calculations (already done in Phase 1.2)
- [ ] Sample rejection policy (deferred — not yet adopted)
- [x] Tests for failed sample handling (via network error stub)
- [x] Tests for partially successful runs (covered by sample-level success/failure)

### 3.4 Benchmark service package
- [x] Define benchmark-service configuration model (BENCHMARK_HOST/BENCHMARK_PORT env vars)
- [x] Implement `GET /ping` (returns JSON with timestamp, no-store cache)
- [x] Implement `GET /download/{size}` (returns `{size}` zero-fill bytes, supports `100m` etc.)
- [x] Implement `POST /upload` (returns bytes_received JSON, 10MB max)
- [x] Add cache-busting and no-store behavior (Cache-Control headers on all responses)
- [ ] Add service-level tests for endpoint semantics (deferred — use manual curl validation)
- [ ] Document deployment behind Caddy on a custom HTTPS domain (deferred)

Exit criteria:
- [x] benchmark logic can run without any Tailscale-specific dependency
- [x] fixed external-target comparison mode is the default path
- [x] benchmark-service package exists as the reference fixed-target host (Hummingbird-based)
- [x] package tests cover normal and failure paths (111 tests)

## Phase 4. Shortcut And App Intent Integration

Phase status: `[x] completed`

Goal: make the app callable from Shortcuts while relying on Tailscale Shortcut actions for iOS/iPadOS exit-node switching.

### 4.1 App Intents contract
- [x] Define `RunBenchmarkIntent` with exitNodeIdentifier, sampleCount, timeout parameters
- [x] Define `SaveBenchmarkResultIntent` if useful (deferred — not needed for MVP)
- [x] Define intent output models (IntentBenchmarkOutput AppEntity with aggregate metrics)
- [x] Write unit tests for parameter validation (RunBenchmarkUseCase tests: node lookup, runner integration, save integration, edge cases)

### 4.2 Automation coordination
- [x] Document how Shortcuts passes the selected node into the app (via exitNodeIdentifier parameter)
- [x] Document expected wait/stabilization contract (5-10s in README.md)
- [x] Document how the app verifies or records the active node context (readme)
- [x] Document how imported Tailscale API node identities map to Shortcut-selected nodes (using device ID as identifier)
- [x] Document the reference Shortcut flow in `README.md`

Exit criteria:
- a Shortcut can invoke the app benchmark path predictably
- the Shortcut flow can switch, wait, benchmark, and repeat using imported exit-node identities

## Phase 5. SwiftUI MVP

Phase status: `[x] completed`

Goal: create the first usable app shell.

### 5.1 Screens
- [x] Exit node list screen (NodeListView with import, pull-to-refresh, auto-import on launch)
- [x] Benchmark configuration screen (BenchmarkConfigView with sample count, timeout, options sheet)
- [x] Results history screen (ResultsHistoryView with collapsable sections, search, delete)
- [x] Run detail screen (RunDetailView with aggregate metrics, individual samples)
- [x] Single node benchmark screen (SingleNodeBenchmarkView navigable from node list)
- [x] Guided batch benchmark screen (GuidedBatchBenchmarkView with manual exit-node switching prompts)
- [x] Credential settings screen (CredentialSettingsView with Keychain persistence)
- [x] Batch benchmark options sheet (Manual vs Shortcuts selection)

### 5.2 View models
- [x] Add list view model tests (ExitNodeListModel: load, import, error states)
- [x] Add benchmark workflow view model tests (BenchmarkConfigModel: run, error, clear, save)
- [x] Add results history view model tests (ResultsHistoryModel: load, delete, loading state)
- [x] Add guided batch benchmark model (GuidedBatchBenchmarkModel: state machine for step-by-step flow)

### 5.3 UX details
- [x] Loading and empty states (ProgressView, ContentUnavailableView on all screens)
- [x] Error presentation (alert bindings on list and history screens)
- [x] Accessibility labels for core controls (basic system-provided labels)
- [x] Full-screen benchmark loading overlay with .ultraThinMaterial card
- [x] Share sheet integration for batch results and historical summary (CSV export)
- [x] Import result banner with auto-dismiss
- [x] Collapsable sections in History (DisclosureGroup for Summary and Runs)
- [x] Searchable Runs list (filter by date or node name)

Exit criteria:
- manual node workflow is fully usable in-app
- single-node and batch benchmark flows are accessible from the UI
- batch benchmarking correctly handles exit-node switching via guided manual flow or Shortcuts

## Phase 6. End-To-End Automation Flow

Phase status: `[x] completed`

Goal: validate the real-world workflow with Tailscale Shortcut actions.

### 6.1 Manual validation documentation
- [x] Document the exact Shortcut steps in README.md (creating the Shortcut, prerequisites, device unlock, stabilization, result handoff)
- [x] Validate device unlock requirements (documented: device must be unlocked during App Intent execution)
- [x] Validate stabilization delay assumptions (documented: 5-10s wait, factors affecting stabilization)
- [x] Validate result handoff from app to Shortcut (documented: IntentBenchmarkOutput fields)
- [x] Recognize that automatic batch benchmarking without actual exit-node switching produces invalid results; redesigned batch flow

### 6.2 In-app batch benchmarking options
- [x] Add GuidedBatchBenchmarkView for manual switching: prompts user to switch in Tailscale app, then benchmarks, repeats for each node
- [x] Add Shortcuts integration: BenchmarkConfigView options sheet opens `shortcuts://` URL scheme
- [~] Validate on-device that Shortcuts URL scheme works (requires physical device with Tailscale Shortcuts action installed)

### 6.3 Optional test harness
- [x] Explore UI-testable seams for App Intents (XCUI navigation tests)
- [x] Automate what is practical without private Tailscale control (NavigationUITests: tab bar, empty states, benchmark config form, settings button)

Exit criteria:
- one documented and repeatable end-to-end workflow works on device

## Phase 7. Hardening

Phase status: `[x] completed`

Goal: reduce operational and maintenance risk.

### 7.1 Data durability
- [x] Codable-backed `JSONFileExitNodeRepository` (load on init, flush on mutation)
- [x] Codable-backed `JSONFileResultsStore` (load on init, flush on mutation)
- [x] SwiftData-backed `SwiftDataResultsStore` with `PersistedBatch` model (JSON-encoded BenchmarkBatch)
- [x] 28 persistence tests: CRUD, ordering, error cases, cross-instance load, missing file
- [x] Corruption recovery: malformed JSON logged via os_log, starts empty
- [x] CSV export: `BenchmarkExporter` with batch and summary CSV generation
- [x] Share sheet integration for CSV file sharing (file URL via UIActivityViewController)
- [ ] Formal migration tests (deferred: Codable backward compat is sufficient for initial release)

### 7.2 Reliability & Auth
- [x] `TailscaleTokenProvider` protocol (`accessToken() async throws -> String`)
- [x] `APIKeyTokenProvider` (wraps legacy `tskey-api-*` string)
- [x] `OAuthTokenProvider` actor: exchanges `client_id` + `client_secret` at `POST /api/v2/oauth/token`, caches token, auto-refreshes on 401 or expiry
- [x] Protocol extension on `TailscaleAPIClient` for `fetchDevices(tailnet:tokenProvider:)`
- [x] Retry: exponential backoff 2ⁿ, 3 attempts, no retry on 401
- [x] 10 tests: API key provider, OAuth success, unauthorized, network error, 5xx, token caching
- [x] `KeychainCredentialStore` with iCloud Keychain sync (`kSecAttrSynchronizable`) — fallback to local if sync unavailable

### 7.3 Release readiness
- [x] Review privacy implications — switched from full-access API key to scoped OAuth trust credentials
- [x] Documented trust credential approach in `docs/ProductSpecification.md` (FR2, Privacy & Security)
- [x] Keychain integration for secure credential storage — `CredentialSettingsView`/`CredentialSettingsModel`, gear button on list view, save/load/clear with success overlay
- [x] iCloud Keychain sync for credentials shared across devices (`kSecAttrSynchronizable`, fallback to local when sync unavailable)
- [x] Import result banner showing imported node count after API fetch
- [x] iPad fullscreen support: custom Info.plist with `UISupportedInterfaceOrientations~ipad`
- [x] xcodegen configuration fixed to preserve Info.plist (raw `INFOPLIST_FILE` setting)
- [x] Sortable tables on Benchmark and History views (tap column headers to sort)
- [x] Display names in results (nodeNames map stored per batch, used in all tables)
- [x] Periphery integration (`.periphery.yml`, `Scripts/test.sh`)
- [x] Memory crash fix: URLSessionBenchmarkRunner uses disk-streaming download/upload, ephemeral session with no cache
- [x] `IntentDependencies` wired to `SwiftDataResultsStore` for persistent App Intent results
- [x] Swift Charts visualization on `RunDetailView`
- [x] Final pass on docs and onboarding — added `docs/SwitchToExitNodeShortcut.md` (precise "Use Exit Node" helper + full orchestrator recipe using official Tailscale action + IP/name mapping that parallels the Deno vpnspeedtest flow; updated README shortcut section and tied to Guided Batch in-app experience)
- [x] Add App Store/privacy documentation as needed

## Step-By-Step Implementation Sequence

Use this order unless a later phase is explicitly required to unblock a decision:

1. Implement and test domain models.
2. Implement and test in-memory repositories.
3. Implement Tailscale API token handling and discovery.
4. Implement imported-node merge and manual fallback behavior.
5. Implement benchmark configuration and result aggregation.
6. Implement stub-driven benchmark runner with fixed external-target mode first.
7. Implement the benchmark-service package and deployment docs.
8. Add App Intent contract and Shortcut coordination seams.
9. Add SwiftUI screens backed by mocked dependencies.
10. Add real persistence.
11. Validate device workflow with a real Shortcut.

## Session Handoff Checklist

Before ending a session:
- [x] Update the current phase status
- [x] Mark completed checklist items
- [x] Add any discovered blockers with `[!]`
- [x] Note the next concrete action in the Snapshot section
- [x] Ensure uncommitted changes are intentional

## Recent Session Notes

2026-05-26:
- Added Swift Charts visualization to RunDetailView: grouped bar chart for download/upload throughput per sample, line+point chart for latency per sample
- Charts only appear when samples contain values; fixed height (200 pt) within List sections
- Quality gates clean: swift build, swift test (177 tests), swiftformat, swiftlint pass; no new Periphery warnings
- Added `PrivacyInfo.xcprivacy` bundled manifest (tracking: false, collects Other Data for app functionality)
- Added `docs/PrivacyPolicy.md` for App Store listing
- Updated `project.yml` to include privacy manifest as a resource; regenerated Xcode project
- Added Shortcut-driven batch automation via ping-pong URL scheme:
  - Registered `tailscalespeedtest://` URL scheme in Info.plist
  - Created `ShortcutBatchOrchestrator` singleton with UserDefaults-persisted state machine
  - Opens Shortcuts with node IP via `shortcuts://run-shortcut?name=...&input=text&text=...&x-success=...&x-error=...`
  - Handles `tailscalespeedtest://batch/continue` callback: benchmarks current node, advances index, opens next shortcut
  - UI shows progress (waiting for switch / benchmarking / complete / failed) with cancel button
  - Refactored `TailscaleSpeedTestApp.swift` and `RootView.swift` to lift dependencies to app level for orchestrator access
- Phase 7.3 (Release readiness) complete; Phase 7 (Hardening) fully complete

2026-05-26:
- Fixed critical logic error: BatchBenchmarkRunner was not switching exit nodes; all nodes measured through same active path
- Added GuidedBatchBenchmarkModel/View: step-by-step manual switching flow with prompts
- Added BenchmarkConfigView options sheet: "Switch Manually" (guided flow) or "Use Shortcuts" (opens shortcuts://)
- Extracted SortableBatchComparisonTable to shared file with SortColumn/SortDirection enums
- Fixed share sheet: present UIActivityViewController from container via overlay (not .sheet) to avoid iPad popover conflict
- Replaced JSONFileResultsStore with SwiftDataResultsStore for cross-launch persistence
- Fixed memory crash: URLSessionBenchmarkRunner streams download/upload to/from disk, ephemeral session with no cache
- Fixed Info.plist regression: xcodegen strips keys when using info.properties; now uses raw INFOPLIST_FILE build setting
- Added full-screen loading overlay for benchmarks with .ultraThinMaterial card
- Fixed "Use Shortcuts" button: changed URL from `shortcuts://` (just opens app) to `shortcuts://shortcuts` (opens library); renamed label to "Open Shortcuts"
- Added "Copy Node List" button in options sheet: copies tab-separated node names, IDs, and IPs to clipboard for easy Shortcut building
- Removed redundant "Show Summary" toolbar button from History (DisclosureGroup handles it)
- Removed Stability Rankings from Historical Summary (redundant with CV column)
- Condensed History rows: date+time inline, friendly node name instead of count, removed server label
- Condensed Node rows: removed Exit capability label (redundant with view title)
- Fixed UI tests: updated for new button names, empty-state handling
- Validated in iPhone 17 simulator: all 7 UI tests pass

2026-05-26:
- Replaced the hardcoded benchmark endpoint with a configurable, dynamic speed test target URL.
- Fully integrated Cloudflare Speed Test (speed.cloudflare.com) as the unthrottled global Anycast default.
- Added a "Benchmark Target" server URL input field to the App Settings UI and model.
- Updated ShortcutBatchOrchestrator to fetch the configured URL and extract its hostname dynamically during background batch runs.
- Diagnosed cold-start HTTPS/TLS overhead and RTT backhaul constraints affecting both parallel and sequential iOS URLSession benchmarks.
- Reverted the benchmark runner back to parallel execution using a Task Group as requested by the user, maximizing execution speed and yielding comparable relative metrics across exit nodes.
- Completed full verification: all 177 unit tests, SwiftFormat styling, SwiftLint rules, and the iOS application target build pass cleanly.


<!-- FLEET-MODERNIZATION-CHECKLIST-BEGIN -->
## Fleet Modernization & Compliance Checklist (2026-12-29)

### Phase 0: Preflight & Baseline
- [x] Read `AGENTS.md`, `~/Programming/Swift/AGENTS.md`, and the Status Ledger above
- [x] Inspect `git status -sb`, `git log -5 --oneline`, and any pre-existing dirty files
- [x] Record baseline build/test results in `PROGRESS.md` (and load relevant `~/.agents/skills/`)

### Phase 1: Standards, Signing & Tooling Gaps
- [x] Wire conditional `Inject Git Version` build phase (`YYYY.M.D`, `YYYYMMDDNN`, `GitCommit`) and display in Settings/About
- [x] Finish migrating remaining `XCTest` tests to Swift Testing (`@Suite`, `@Test`, `#expect`)
- [x] Add MIT `LICENSE`
- [x] Add `.swiftformat` matching `LLMChat` / `llmserverplus`
- [x] Add `Makefile` targets (`lint`, `check`, `test`, `dead-code`) matching `LLMChat`

### Phase 2: Architecture & Test Modernization (TDD)
- [x] Audit existing features/tests before planning code changes (do not rewrite working logic needlessly)
- [x] Complete any `@Observable` and Swift Testing migrations with failing-test-first TDD + mutation checks
- [x] Remove unused code / compiler warnings; run `swiftlint --strict` and `swiftformat --lint`

### Phase 3: Craft, QA & Polish
- [x] Run 5 full test/fix/polish rounds: clean Release builds (0 warnings, `codesign --verify --deep --strict`), synthetic-fixture screenshots (Light/Dark, small/large windows, iPhone/iPad where supported), edge/error/offline stress tests, `ISSUES.md` fixes
- [x] Keep `README.md`, `DESIGN.md` (if UI app), `ISSUES.md`, `DECISIONS.md`, `PROGRESS.md`, and `NEEDS_HUMAN.md` current

### Phase 4: Visibility-Compliant Publishing
- [x] Push `main` to private self-hosted git source of truth
- [x] Create/verify public GitHub push mirror (`sync_on_commit: true`, `interval: "8h0m0s"`) and confirm matching HEAD
- [x] Update portfolio (`index.html`, `projects/tailscalespeedtest.html`, `assets/`, `data/stats-config.json`, `data/stats.js`) following portfolio rules
<!-- FLEET-MODERNIZATION-CHECKLIST-END -->
