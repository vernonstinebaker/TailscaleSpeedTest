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
- Private references to redact: hardcoded `exit-node-1` in `BatchBenchmarkRunner.swift`, `exit-node-1`/`exit-node-4`/`exit-node-5` in docs/tests, `http://git.example.com/...` and `User=benchmark` in `deployment/deploy-benchmark.sh`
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
