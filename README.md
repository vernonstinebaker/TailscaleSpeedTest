# TailscaleSpeedTest

<p align="center">
  <img src="docs/assets/AppIcon-1024.png" alt="TailscaleSpeedTest app icon" width="128" height="128" />
</p>

TailscaleSpeedTest is an iOS and iPadOS SwiftUI utility for benchmarking Tailscale exit nodes and comparing their throughput and latency over time against a fixed external target.

## Architecture

- **`Sources/TailscaleSpeedTestCore`** — Foundation-only SwiftPM library containing domain models, validation, persistence protocols (`ExitNodeRepository`, `ResultsStore`), Tailscale API client & OAuth token provider, CSV exporter, benchmark runner (`URLSessionBenchmarkRunner`), and `@MainActor @Observable` view models.
- **`Sources/TailscaleSpeedTestBenchmarkService`** — Hummingbird 2 HTTP executable implementing `/ping`, streaming `/download/:size` (bounded to 100 MB), and `/upload` (10 MB limit, `413` on overflow) with `Cache-Control: no-store`.
- **`Sources/TailscaleSpeedTestApp`** — SwiftUI app shell for iPhone and iPad using JSON `project.xcproj`, SwiftData persistence for benchmark batches, JSON file storage for exit nodes, Keychain credential storage, Swift Charts run visualizations, manual node CRUD, and Settings/About fleet version display.
- **`Sources/TailscaleSpeedTestAppIntents`** — `RunBenchmarkIntent` and `TailscaleSpeedTestShortcuts` App Shortcuts integration.

## Features

- **API-first discovery with manual fallback:** Import exit-node candidates from the Tailscale Admin API using scoped OAuth client credentials (recommended) or a legacy API key, stored in Keychain. Refreshing from the API preserves manual nodes and manual overrides on ID collisions. Add, edit, search, and delete manual nodes directly in the Nodes tab.
- **Configurable fixed target:** Defaults to `https://speed.cloudflare.com` and supports any custom HTTPS host serving `/ping`, `/download/{size}`, and `/upload`. Nodes matching the target host are automatically excluded to prevent self-targeted runs.
- **Manual Guided Batch & Shortcuts automation:**
  - **Switch Manually:** Guided step-by-step flow that lets you copy each node name, switch in the Tailscale app, wait for stabilization, and record the whole batch in one comparable History entry.
  - **Automate via Shortcuts:** Uses `shortcuts://x-callback-url/run-shortcut` with `tailscalespeedtest://batch/continue` and `/error` callbacks (plus `RunBenchmarkIntent` for standalone Shortcuts workflows).
- **Results History & Charts:** Searchable batch list, responsive sortable summary table (zero-clip compact rows on iPhone, full 7-column grid on iPad), Swift Charts throughput and latency graphs with VoiceOver summaries, and RFC 4180 CSV export.
- **Onboarding & First-Launch Choice:** Enter Tailscale API credentials on launch or tap **Skip for Now (Manual Mode)**.
- **Version Stamp:** Conditional `Inject Git Version` build phase stamps `CFBundleShortVersionString` (`YYYY.M.D`), `CFBundleVersion` (`YYYYMMDDNN`), and `GitCommit` only when changed (preserving the incremental CodeSign seal), displayed under **Settings -> About**.

## Honest Strengths & Limitations

**Strengths**
- Uses only public Apple APIs and official Tailscale Shortcut actions — no private APIs, UI scraping, or unsupported VPN control.
- Core logic is cleanly testable via SwiftPM with zero SwiftUI/UIKit dependency.
- Streaming download/upload and ephemeral URLSession configuration avoid in-memory buffering spikes and HTTP caching artifacts.

**Limitations**
- Exit-node switching cannot be performed silently inside the app on iOS/iPadOS; it requires the Tailscale app (Guided mode) or Tailscale's **Use Exit Node** Shortcut action with the device unlocked.
- Each sample measures latency, download, and upload concurrently (`TaskGroup`) for speed and relative comparison, so reported latency reflects **loaded latency** rather than idle RTT.
- Physical-device Shortcuts URL-scheme round-tripping and live Tailscale API imports require user credentials and an unlocked device with the Tailscale app installed (see `NEEDS_HUMAN.md` if present).

## Shortcut Flow & Exit Node Switching

See **`docs/SwitchToExitNodeShortcut.md`** for the full helper shortcut and orchestrator recipe.

Key contracts:
- **Stabilization:** Wait 5–10 seconds after switching exit nodes before benchmarking.
- **Device unlock:** Keep the device unlocked during Shortcuts runs.
- **Node identifiers:** Pass the exact `displayName` (or Tailscale IP) to Tailscale's **Use Exit Node** action, and the node identifier (or display name fallback) to **Run Benchmark**.

## Build, Test & Quality Gates

```bash
# SwiftPM build & unit tests (Swift Testing)
swift build
swift test

# Lint & formatting
swiftlint --strict
swiftformat Sources Tests --lint

# Makefile shortcuts
make lint
make build
make test
make check
make dead-code
```

### Xcode Project & Signing

- Hand-maintained Xcode 27.2 JSON project: `TailscaleSpeedTest.xcodeproj/project.xcproj` (canonicalized with `xcprojformatter --update`).
- Team IDs are never committed. Copy `Config/Local.xcconfig.example` to `Config/Local.xcconfig` (gitignored) and set `DEVELOPMENT_TEAM`.
- UI tests (`TailscaleSpeedTestUITests`) use XCUIAutomation and can also be exercised with synthetic demo fixtures by passing `--demo-fixtures` at launch.

```bash
# Build iOS Simulator target
xcodebuild build \
  -project TailscaleSpeedTest.xcodeproj \
  -scheme TailscaleSpeedTest \
  -destination 'generic/platform=iOS Simulator'
```

## Screenshots (Synthetic Demo Fixtures)

All screenshots use synthetic in-memory fixtures (`--demo-fixtures`) — no live tailnet hostnames, IPs, or credentials.

| iPhone Nodes (Light / Dark) | iPhone History (Light / Dark) | iPhone Run Charts (Light / Dark) |
|---|---|---|
| <img src="docs/screenshots/iphone-nodes-light.png" width="180" alt="iPhone Nodes Light" /> <img src="docs/screenshots/iphone-nodes-dark.png" width="180" alt="iPhone Nodes Dark" /> | <img src="docs/screenshots/iphone-history-light.png" width="180" alt="iPhone History Light" /> <img src="docs/screenshots/iphone-history-dark.png" width="180" alt="iPhone History Dark" /> | <img src="docs/screenshots/iphone-run-detail-charts-light.png" width="180" alt="iPhone Throughput Chart Light" /> <img src="docs/screenshots/iphone-run-detail-latency-dark.png" width="180" alt="iPhone Latency Chart Dark" /> |

| iPad History (7-column Grid, Light) | iPad Run Detail Charts (Dark) | iPad Settings & Version (Light) |
|---|---|---|
| <img src="docs/screenshots/ipad-history-light.png" width="260" alt="iPad History Light" /> | <img src="docs/screenshots/ipad-run-detail-dark.png" width="260" alt="iPad Run Detail Dark" /> | <img src="docs/screenshots/ipad-settings-light.png" width="260" alt="iPad Settings Light" /> |

## Synthetic Demo Fixtures

Launch with `--demo-fixtures` to populate in-memory sample exit nodes and benchmark batches using synthetic data (`exit-north-1`, `exit-east-2`, `exit-west-3`, `benchmark.example.com`) without touching persisted storage or credentials.

## Verification

- `swift test`: 196 Swift Testing tests across 4 suites (plus 5/5 mutation checks caught)
- `TailscaleSpeedTestTests` (iOS Simulator): 5 Swift Testing tests
- `TailscaleSpeedTestUITests` (iPhone 17 Pro Max & iPad Pro 13-inch M5 Simulators): 8 XCUIAutomation tests including Light & Dark synthetic screenshot capture
- `swiftlint --strict`: 0 violations across 85 files
- `swiftformat Sources Tests --lint`: 0 files require formatting

## Documentation

- `docs/ProductSpecification.md` — product requirements and BDD scenarios
- `docs/BenchmarkHost.md` — fixed external target deployment design
- `docs/SwitchToExitNodeShortcut.md` — Shortcuts setup guide
- `docs/PrivacyPolicy.md` — privacy policy matching `PrivacyInfo.xcprivacy`
- `DESIGN.md` — visual and accessibility design system
- `PLAN.md` — phased plan and session ledger
- `DECISIONS.md` · `ISSUES.md` · `PROGRESS.md`

## License

MIT — see `LICENSE`.
