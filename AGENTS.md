# AGENTS.md

Instructions for AI coding agents working on TailscaleSpeedTest.

## Project Identity

- Product: `TailscaleSpeedTest`
- Platform focus: iPhone and iPad first
- UI stack: SwiftUI
- Development model: Swift Package Manager for core logic, Xcode (JSON project format) for the application shell, App Intents, and UI tests
- Primary goal: compare Tailscale exit node performance on iOS/iPadOS using supported platform automation and first-party app code

## Product Scope

TailscaleSpeedTest is an iOS/iPadOS utility for benchmarking Tailscale exit nodes and presenting comparable results across nodes and runs. It is not a generic VPN client, not a network diagnostics suite, and not a replacement for the macOS Deno tooling.

The app should:
- maintain a list of candidate exit nodes
- import or refresh node metadata from the Tailscale API as the primary discovery path
- measure download, upload, latency, and test timing in-app
- integrate with Shortcuts/App Intents so a Shortcut can orchestrate exit-node switching through the Tailscale app
- ship a dedicated benchmark-service executable that can be deployed behind Caddy as the fixed external target
- persist historical results for comparison

The app should not:
- attempt to control Tailscale through private APIs
- depend on jailbroken or unsupported iOS capabilities
- rely on scraping Tailscale UI text

## Before You Plan

Audit the repository before proposing new work. Search the codebase and tests for the feature or bug first. If the capability already exists, do not create a new implementation phase for it. Update the existing plan or continue the current phase instead.

When resuming from a broken session:
- read `PLAN.md` first
- inspect the current phase status checkboxes
- inspect git status and latest commits
- verify whether source code already passed the relevant quality gates before restarting work

## Source Of Truth

- `PLAN.md` is the authoritative task tracker and sequencing document
- `docs/ProductSpecification.md` is the authoritative product behavior document
- `TailscaleSpeedTest.xcodeproj/project.xcproj` is the authoritative Xcode project definition (JSON format — edit it directly)
- `Package.swift` is the authoritative SwiftPM package definition
- `.periphery.yml` is the authoritative Periphery configuration

Edit `project.xcproj` directly (then run `xcprojformatter --update TailscaleSpeedTest.xcodeproj`), or use the `xcodeproj` CLI for settings, targets, and groups. Full reference: the workspace root `AGENTS.md`.

## Architecture Rules

1. Keep the core domain and benchmarking logic in SwiftPM targets with no SwiftUI dependency.
2. Keep Tailscale orchestration behind protocols. App code must not assume a single automation transport forever.
3. Model app-side automation as an explicit seam:
   - `ExitNodeRepository`
   - `BenchmarkRunner`
   - `ResultsStore`
4. Use App Intents for any automation entry points owned by this app.
5. Treat Tailscale Shortcut actions as external system dependencies, not internal implementation details.
6. Prefer value types and immutable models.
7. `@Observable` view models should be `@MainActor`.
8. Do not mix measurement logic into views.
9. All persistence and network clients must be dependency-injected and testable.
10. Avoid private Apple or Tailscale APIs.

## TDD Workflow

Work in tight red/green/refactor loops.

1. Add or update a failing test.
2. Implement the minimum code required to pass.
3. Refactor without changing behavior.
4. Run the relevant quality gates.
5. Update `PLAN.md` to mark the completed step.

For UI-heavy work, still drive as much logic as possible from package-level unit tests before touching SwiftUI views.

## Definition Of Done

A task is not done until all of the following are true:

### 1. Build succeeds

- `swift build` succeeds for package targets
- `xcodebuild -list -project TailscaleSpeedTest.xcodeproj` parses
- Xcode app target builds for the intended simulator or device destination

### 2. Tests pass

- `swift test` passes
- relevant Xcode unit tests pass
- relevant UI tests pass when the change touches app flows or App Intents

### 3. Coverage is appropriate

Minimum expectations:

- domain models: decoding, encoding, equality, edge cases
- repositories: happy path, persistence failures, migration/default behavior
- API clients: request construction, response mapping, auth failures, malformed payloads
- benchmark logic: timing, sample aggregation, cancellation, network errors
- view models: state transitions and recovery paths
- App Intents: parameter validation and output mapping

### 4. Quality gates are clean

Run these before completing a meaningful phase:

```bash
swift build
swift test
swiftformat --lint .
swiftlint --strict
periphery scan --skip-build
```

```bash
xcodebuild test \
  -project TailscaleSpeedTest.xcodeproj \
  -scheme TailscaleSpeedTest \
  -destination 'platform=iOS Simulator,name=iPhone 16'
```

### 5. Documentation is updated

Update these when behavior changes:

- `docs/ProductSpecification.md`
- `PLAN.md`
- `README.md`

## Code Style

- Follow Swift 6 style and strict concurrency where feasible
- Prefer small focused types over large managers
- No force unwraps outside tightly scoped test fixtures
- Minimal comments; comments should explain why, not restate the code
- One primary type per file
- File names match primary types

## Project Layout

```text
Sources/
  TailscaleSpeedTestCore/         Core domain, repositories, protocols, use cases
  TailscaleSpeedTestBenchmarkService/ Fixed-target benchmark host executable
  TailscaleSpeedTestApp/          SwiftUI app entry and screens
  TailscaleSpeedTestAppIntents/   App Intents exposed to Shortcuts
Tests/
  TailscaleSpeedTestCoreTests/    Package-level tests
  TailscaleSpeedTestAppTests/     App-level unit tests when Xcode project exists
  TailscaleSpeedTestUITests/      UI automation tests
docs/
  ProductSpecification.md
  BenchmarkHost.md
deployment/
  caddy/
Scripts/
  test.sh
```

## Recovery Protocol

If the session is interrupted:

1. Read `PLAN.md` and identify the first unchecked item in the current phase.
2. Run `git status --short`.
3. Inspect the most recent commit message.
4. Re-run the narrowest relevant tests before writing new code.
5. Continue from the first incomplete step rather than starting a new phase.

## Common Commands

```bash
swift build
swift test
swiftformat --lint .
swiftlint --strict
periphery scan --skip-build
./Scripts/test.sh
```

## Commit Guidance

- Keep commits phase-oriented
- Prefer format: `phase N: <summary>`
- Do not bundle unrelated refactors with functional work

## Current Product Constraints

- iOS/iPadOS cannot use the macOS Deno script directly
- Tailscale API discovery should be treated as the primary node source for this personal-use app
- exit-node switching should be treated as Shortcut-driven
- device may need to be unlocked for Tailscale Shortcut actions
- benchmark comparisons should default to fixed external-target mode for apples-to-apples runs
- the fixed benchmark target should be a dedicated public HTTPS host, fronted by Caddy, and must not be measured against itself in the same comparison run

## Skills

Apple-published agent skills are installed in `~/.agents/skills/` (exported from Xcode 27 with `xcrun agent skills export`) and are auto-discovered by OpenCode. Load the relevant skill before working in its area — do not rely on training memory for these topics.

- **`swiftui-whats-new-27`** — SDK 27 SwiftUI changes. **Read before fixing any SwiftUI compile error after an SDK bump** — `@State` became a macro and the obvious fix is wrong (`references/state-macro.md`). Also `reorderable()` drag-to-reorder, `swipeActions()` outside `List`, toolbar overflow/visibility, `sheet(item:)` dialogs, `AsyncImage` caching.
- **`swiftui-specialist`** — Idiomatic SwiftUI — dataflow, `@Observable` invalidation, Environment/`@Entry`, animation, `ForEach`/`List` row identity, localization, soft-deprecated APIs.
- **`uikit-app-modernization`** — UIKit multi-window modernization — `UIScreen.main`, `interfaceOrientation`, app/scene lifecycle, safe-area inset updates.
- **`app-intents-specialist`** — App Intents best practices — `perform()` execution model, entities and queries, `AppEnum`, parameter summaries, donation, localization, App Shortcut phrases.
- **`app-intents-whats-new-27`** — iOS 26/27 App Intents — `IntentModes`/`supportedModes`, `continueInForeground`, `UndoableIntent`, `requestChoice`, `CancellableIntent`, `LongRunningIntent`, `SnippetIntent`, Visual Intelligence, Spotlight indexing/`IndexedEntityQuery`, `SyncableEntity`, schema adoption, `AppIntentsTesting`.
- **`device-interaction`** — Verify UI on device or simulator — screenshots, UI hierarchy, touch interactions. Use when asked to confirm a UI change actually works.
- **`modernize-tests`** — Modernize tests — migrate XCTest to Swift Testing and adopt current patterns (`@Suite`, `@Test`, `#expect`).
- **`audit-xcode-security-settings`** — Audit and enable Xcode security build settings — compiler warnings, static analyzer checkers, Enhanced Security (pointer authentication, memory tagging, typed allocators, checked pointer arithmetic).
