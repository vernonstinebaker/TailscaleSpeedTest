# PLAN.md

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
- Current objective: Credential settings UI live — Keychain with iCloud sync, helper banner for import feedback, credential status indicator
- Next recommended action: Swift Charts visualization on RunDetailView, final docs pass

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
- [ ] Document deployment behind Caddy on `benchmark.example.com` (deferred)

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
- [x] Exit node list screen (NodeListView with import, add manual, delete)
- [x] Benchmark configuration screen (BenchmarkConfigView with node picker, sample count, timeout)
- [x] Results history screen (ResultsHistoryView with run list, delete)
- [x] Run detail screen (RunDetailView with aggregate metrics, individual samples)

### 5.2 View models
- [x] Add list view model tests (ExitNodeListModel: load, delete, import, save manual)
- [x] Add benchmark workflow view model tests (BenchmarkConfigModel: run, error, clear, save)
- [x] Add results history view model tests (ResultsHistoryModel: load, delete, loading state)

### 5.3 UX details
- [x] Loading and empty states (ProgressView, ContentUnavailableView on all screens)
- [x] Error presentation (alert bindings on list and history screens)
- [x] Accessibility labels for core controls (basic system-provided labels)

Exit criteria:
- manual node workflow is fully usable in-app

## Phase 6. End-To-End Automation Flow

Phase status: `[x] completed`

Goal: validate the real-world workflow with Tailscale Shortcut actions.

### 6.1 Manual validation documentation
- [x] Document the exact Shortcut steps in README.md (creating the Shortcut, prerequisites, device unlock, stabilization, result handoff)
- [x] Validate device unlock requirements (documented: device must be unlocked during App Intent execution)
- [x] Validate stabilization delay assumptions (documented: 5-10s wait, factors affecting stabilization)
- [x] Validate result handoff from app to Shortcut (documented: IntentBenchmarkOutput fields)

### 6.2 Optional test harness
- [x] Explore UI-testable seams for App Intents (XCUI navigation tests, add-manual-node flow)
- [x] Automate what is practical without private Tailscale control (NavigationUITests: tab bar, empty states, benchmark config form, add manual form)

Exit criteria:
- one documented and repeatable end-to-end workflow works on device

## Phase 7. Hardening

Phase status: `[~] in progress`

Goal: reduce operational and maintenance risk.

### 7.1 Data durability
- [x] Codable-backed `JSONFileExitNodeRepository` (load on init, flush on mutation)
- [x] Codable-backed `JSONFileResultsStore` (load on init, flush on mutation)
- [x] 28 persistence tests: CRUD, ordering, error cases, cross-instance load, missing file
- [x] Corruption recovery: malformed JSON logged via os_log, starts empty
- [x] CSV export: `BenchmarkRunCSVExporter` with ISO 8601 timestamps and aggregate metrics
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
- [ ] Swift Charts visualization on `RunDetailView`
- [ ] Final pass on docs and onboarding
- [ ] Add App Store/privacy documentation as needed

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
- [ ] Ensure uncommitted changes are intentional
