# PROGRESS.md

## 2026-12-30 — Phase 0: Preflight & Baseline

### Environment
- Host Xcode: `Xcode 27.3 (27C47)`, Swift `6.4.4`, `arm64-apple-macosx27.4.0`
- Tools: `swiftlint 0.64.8`, `swiftformat`, `periphery`, `xcprojformatter`, `xcodeproj`, `gt 2.1.0`, `gh 2.108.0`
- Disk space: `416Gi` available on `/`
- Remote UI/screenshot host: SSH reachable, Xcode 27.0, iPhone & iPad simulators available (`299Gi` free)
- Connected/paired physical devices: 1 connected iPad, 1 paired iPhone (device names/UDIDs intentionally omitted)
- Existing git state: HEAD `def9466`, dirty files `AGENTS.md` and `PLAN.md` (fleet prep from 2026-12-29)
- Remotes: Gitea `vds/TailscaleSpeedTest` exists (public, default branch `main`, no push mirror yet); GitHub `vernonstinebaker/TailscaleSpeedTest` does not exist yet
- Skills loaded: `swiftui-specialist`, `swiftui-whats-new-27`, `llmchat-mac-settings-ui`, `modernize-tests`, `device-interaction`, `audit-xcode-security-settings`

### Baseline Verification
- `swift build`: succeeded (25.51s)
- `swift test`: passed (177 Swift Testing tests in 3 suites; `BenchmarkExporterTests` XCTest present)
- `swiftlint --strict`: 0 violations on legacy permissive `.swiftlint.yml`
- `swiftformat --lint .`: failed (1 file: `BenchmarkTargetResolverTests.swift` `redundantThrows`; missing `.swiftformat`)
- `periphery scan --skip-build`: failed (no `.build/debug/index/store`)
- `xcodebuild -list` / iOS Simulator build: failed due to empty/corrupt SwiftPM bare repo cache entry for `async-http-client` (`refs/` empty); investigating `-disablePackageRepositoryCache`

### Baseline Audit Findings
- Missing `LICENSE` (MIT), `.swiftformat`, `Makefile`, `Assets.xcassets/AppIcon.appiconset/`, `Inject Git Version` build phase, `DESIGN.md`
- Committed `legacy-team-id` in `TailscaleSpeedTest.xcodeproj/project.xcproj`
- Private references to redact: hardcoded personal hostname in `BatchBenchmarkRunner.swift`, personal aliases in docs/tests, private git server URL and username in `deployment/deploy-benchmark.sh`
- Remaining XCTest unit tests: `Tests/TailscaleSpeedTestCoreTests/BenchmarkExporterTests.swift`, `Tests/TailscaleSpeedTestAppTests/AppViewModelTests.swift` (`NavigationUITests.swift` stays XCTest/XCUIAutomation)
- Functional/concurrency bugs cataloged in `ISSUES.md`

## 2026-12-30 — Phase 1 & Phase 2: Standards, Signing, Versioning, Core Fixes & TDD

### Completed
- Added `LICENSE` (MIT, Copyright (c) 2026 Vernon Stinebaker), `.swiftformat`, strict `.swiftlint.yml`, `Makefile`, `DESIGN.md`, `Scripts/periphery-isolated.sh`
- Created custom opaque RGB 1024x1024 app icon into `Sources/TailscaleSpeedTestApp/Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png` and `docs/assets/AppIcon-1024.png`
- Updated `TailscaleSpeedTest.xcodeproj/project.xcproj`: removed committed `legacy-team-id`, enabled `CODE_SIGN_STYLE = Automatic`, `SWIFT_STRICT_CONCURRENCY = complete`, security compiler warnings, wired `Assets.xcassets`, added conditional `Inject Git Version` build phase, canonicalized with `xcprojformatter --update`
- Updated `Info.plist` version placeholders (`0.0.0`, `0`, `unknown`) and `PrivacyInfo.xcprivacy` (`NSPrivacyAccessedAPICategoryUserDefaults` `CA92.1`)
- Scrubbed private hostnames/Gitea URLs/user references across `Sources/`, `Tests/`, `docs/`, `deployment/`, `README.md`, and `project.xcproj` (0 grep hits remaining)
- Fixed Core & App bugs (manual node preservation on API import, strict IPv4/IPv6 validation, exact target host matching, `URLSessionBenchmarkRunner` timeout/monotonic clock/cancellation/chunked upload, RFC 4180 CSV escaping + ISO 8601 dates, `OAuthTokenProvider` cancellation propagation, `InMemoryCredentialStore` lock + non-destructive `KeychainCredentialStore` update, bounded streaming benchmark service, `CredentialSettingsModel` Save/Cancel semantics & strict URL validation, nested `NavigationStack` removal, `SortableSummaryTable` column-sort fix + horizontal scroll, `GuidedBatchBenchmarkModel` unified batch save, `ShortcutBatchOrchestrator` bounds check & deduped save, `SwiftDataResultsStore.deleteRun`, manual Exit Node CRUD sheet, Onboarding skip, About version stamp, synthetic `--demo-fixtures`)
- Migrated `BenchmarkExporterTests` and `AppViewModelTests` from XCTest to Swift Testing (`NavigationUITests` stays XCUIAutomation)

### Verification
- `swiftformat Sources Tests --lint`: `0/84 files require formatting`
- `swiftlint --strict`: `0 violations, 0 serious in 84 files`
- `swift build`: clean (3.65s)
- `swift test`: `196 tests in 4 suites passed` (0.139s)
- 5/5 mutation checks caught & restored cleanly (including runtime M5 RFC 4180 quoting check)
- `xcodebuild build` (iOS Simulator): `** BUILD SUCCEEDED **` (0 warnings)

## 2026-12-30 — Phase 3: 5 UI/UX QA & Polish Rounds (Remote Simulators)

- **Round 1 (`434139d`)**: Fixed async demo fixture seeding race (`initialNodes`/`initialBatches`), isolated `UI-TESTING` to empty in-memory storage, ensured `Library/Application Support` exists before SwiftData init (`ISS-026`..`ISS-028`), centered `ContentUnavailableView`, added `--demo-onboarding` and screenshot capture harness.
- **Round 2**: Re-ran on isolated iPhone 17 Pro Max (iOS 27.0) simulator — 5/5 app tests + 8/8 UI tests passed, 13 Light + 13 Dark screenshots inspected. Logged `ISS-029`..`ISS-035` (needle bars/legend, clipped History grid header on iPhone, Onboarding Skip below fold, Settings title/Clear/Copy, flat CTAs, stretched `List` `Label`s, Light-mode contrast).
- **Round 3 (`22ab979`)**: Adaptive WCAG AA `AppTheme` Light/Dark palette, categorical `S1`/`S2`/`S3` Swift Charts with legend & monotone area latency chart, responsive `SortableSummaryTable` (compact rows on iPhone, 7-column Grid on iPad), separated History sections, Onboarding Skip toolbar action, inline Settings title + disabled Clear + Copy Version Info, prominent CTAs, tight badge `HStack`s, Copy Name & Copy IP in Guided Benchmark. Verified 5/5 + 8/8 passed, 14 Light + 14 Dark PNGs inspected. Logged `ISS-036`..`ISS-038`.
- **Round 4 (`c84822d`)**: Fixed latency `AreaMark` baseline bleed (`yStart: lowerBound` + gradient fade), added `AppTheme.onAccent` (`#FFFFFF` Light / `#042F2E` Dark, 10.8:1 contrast on `#2DD4BF`), upgraded compact subline to `.secondary`. Verified 5/5 + 8/8 passed on iPhone 17 Pro Max (14 Light + 14 Dark PNGs clean). Caught `ISS-039` (iPad sheet clipping `About`/`Get Started`) and `ISS-040` (iPadOS 27 floating pill tab bar outside `app.tabBars`).
- **Round 5 (`633d741`)**: Applied `.presentationSizing(.page)` to Settings and Onboarding sheets and added `tabButton(_:in:)` fallback in `NavigationUITests`. Verified on BOTH iPad Pro 13-inch (M5) (5/5 app + 8/8 UI tests, 14 Light + 14 Dark PNGs) AND iPhone 17 Pro Max (5/5 app + 8/8 UI tests, 14 Light PNGs). Inspected Settings, Onboarding, History 7-col Grid, Batch Detail, Benchmark, Guided Benchmark, and Swift Charts across Light & Dark — 0 functional bugs, 0 visual flaws.
- Curated 11 synthetic screenshots into `docs/screenshots/`; scrubbed residual private references from repo markdown docs.

## 2026-12-30 — Periphery Script Fix & Legacy Git History Rewrite

- Updated `Scripts/periphery-isolated.sh` to auto-detect Swift 6.4+ `.build/out` (with fallback to `.build/debug/index/store`), drop invalid `--project` flag, and run with `--disable-update-check --strict`.
- Removed 6 superfluous `// periphery:ignore` comments in `BenchmarkSample.swift`, `ExitNode.swift`, `TailscaleDTOs.swift`, and `TailscaleTokenProvider.swift`.
- Rewrote legacy git history with `git-filter-repo` (file contents and commit messages) to scrub the legacy team ID, old private hostnames/domain strings, and local paths while preserving bundle ID continuity and Tailscale public doc examples.
- Force-pushed rewritten `main` to Gitea, synced public GitHub mirror, and reinstalled Release build on connected physical devices.
