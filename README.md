# TailscaleSpeedTest

TailscaleSpeedTest is a planned SwiftUI utility for iPhone and iPad that benchmarks Tailscale exit nodes and compares their performance over time.

This repository is intentionally scaffolded around:
- a Swift Package Manager core for testable domain logic
- a Swift Package Manager benchmark-service executable for the fixed external target
- an Xcode/XcodeGen application shell for SwiftUI, App Intents, and device testing
- a detailed product specification and TDD-first implementation plan

## Shortcut Flow & Exit Node Switching

TailscaleSpeedTest relies on **Tailscale's own Shortcut actions** for exit-node switching (the app never uses private APIs). The official action is **Use Exit Node** (accepts machine name or Tailscale IP — exactly like the `tailscale set --exit-node <ip>` step in the Deno vpnspeedtest reference).

The primary in-app experience that parallels the Deno multi-node comparison is the **Guided Batch Benchmark** (Benchmark tab): it walks you through a list of nodes against a fixed external target, records results, and produces a shareable batch summary. Use a switch helper shortcut (below) to make the manual switch step fast and repeatable.

For full Shortcut-driven orchestration (device stays unlocked), combine **Use Exit Node** (Tailscale) + **Wait** + the app's **Run Benchmark** App Intent.

See the complete, up-to-date recipe with exact creation steps, variable setup, node ID mapping, and a full orchestrator example:

**→ docs/SwitchToExitNodeShortcut.md**

### Key Contracts (still apply)

- **Stabilization**: After Use Exit Node, wait at least 5 s (recommended 10 s) before benchmarking. Factors: Tailscale version, routes, NAT vs relay.
- **Device unlock**: Required on iOS for all exit node actions and for the Run Benchmark intent when it performs network work. The shortcut pauses if the device locks.
- **Node identifiers**:
  - For **Use Exit Node** (switch): the Tailscale IP (preferred, matches Deno) or machine name stored in the app.
  - For **Run Benchmark** intent: the exact Exit Node Identifier shown in the app's node detail (usually the stable Tailscale API device ID for imported nodes, or the value you entered manually).
- **Result handoff**: Run Benchmark returns an IntentBenchmarkOutput with averages, sample counts, and success count. Feed these to Notes, Numbers, Files, or another action.
- **Fixed-target comparisons**: The app's benchmark intent uses a fixed external target by default (matching the Deno `--fixed` mode for apples-to-apples runs).

The old manual steps have been replaced by the detailed, tested recipe in the new document above. It also covers using the helper directly from the app's Guided Batch prompts.

### Prerequisites

- Tailscale app installed with at least one exit node configured
- Device unlocked (Shortcuts require device unlock for app interactions)
- Tailscale API key stored in the app for node discovery (optional, manual entry also works)
- Benchmark service deployed at `benchmark.example.com` or equivalent

### Node Identity Mapping

Exit nodes imported from the Tailscale API use the device ID (`device.id`) as the `ExitNodeIdentifier`. When Shortcuts switches to a node, the identifier visible in the Tailscale Shortcut action may differ from the API device ID. The user must ensure the Shortcut passes the identifier that matches the app's repository.

To discover node identifiers:
1. Import nodes from the Tailscale API via the app's Nodes tab (Import button)
2. View the node detail to see the identifier
3. Use that identifier in your Shortcut

### Stabilization Contract

After the Tailscale Shortcut action switches exit nodes, the network stack needs time to stabilize before benchmarking. The Shortcut should wait at least 5 seconds (recommended: 10 seconds) before invoking the benchmark intent. This wait allows DNS, routing tables, and TCP connections to settle through the new exit node.

Factors that influence stabilization time:
- Tailscale version and platform
- Number of routes being advertised
- Network complexity at the exit node location
- Whether a direct connection (NAT traversal) or relay is used

### Device Unlock Requirements

App Intents require the device to be unlocked when the intent performs work that involves app-specific data or network access. Ensure the device is unlocked during the entire Shortcut execution. If the device locks:
- The Shortcut will pause at the "Run Benchmark" step
- You must unlock the device to continue
- The timeout may expire before you unlock, causing a failure

### Result Handoff

The `RunBenchmarkIntent` returns an `IntentBenchmarkOutput` object containing:
- `averageLatencyMs` (Double?): mean ping latency
- `averageDownloadMbps` (Double?): mean download throughput
- `averageUploadMbps` (Double?): mean upload throughput
- `sampleCount` (Int): total samples requested
- `successCount` (Int): successful samples
- `nodeIdentifier` (String): the exit node identifier
- `timestamp` (Date): when the benchmark was initiated

In Shortcuts, these values appear as "Result" fields from the "Run Benchmark" action and can be passed to subsequent actions (e.g., append to Notes, add to Numbers table, send via Message).

### Example Shortcut Pseudocode

```
For each node in [exit-node-1, exit-node-2, exit-node-3]:
    "Connect to exit node [node]"  (Tailscale action)
    Wait 10 seconds
    "Run Benchmark" with (nodeIdentifier: node, sampleCount: 3)
    Save result
    Wait 5 seconds
End Repeat
```

The app exposes `RunBenchmarkIntent` which accepts:
- `exitNodeIdentifier` (string, required): matches `ExitNodeIdentifier.rawValue`
- `sampleCount` (integer, default: 3): number of measurement samples per run
- `timeout` (double, default: 30): per-sample timeout in seconds

The intent returns an `IntentBenchmarkOutput` entity with average latency, download, and upload metrics.

## UI Tests

The app includes XCUI automation tests in `Tests/TailscaleSpeedTestUITests/` covering:
- Tab bar navigation (Nodes, Benchmark, History)
- Empty state display for each tab
- Add manual node form access
- Benchmark configuration screen layout

Run with Xcode:
```bash
xcodegen generate
xcodebuild test \
  -project TailscaleSpeedTest.xcodeproj \
  -scheme TailscaleSpeedTest \
  -destination 'platform=iOS Simulator,name=iPhone 16'
```

## Unit Tests

Package-level tests cover domain models, repositories, API client, import service,
validation, benchmark runner, view models, and use cases:

```bash
swift test
```

128 tests covering all core logic.

## Quick Start

```bash
# Build and run all package tests
swift build
swift test

# Lint
swiftformat --lint .
swiftlint --strict

# Generate Xcode project and run app tests
xcodegen generate
xcodebuild test \
  -project TailscaleSpeedTest.xcodeproj \
  -scheme TailscaleSpeedTest \
  -destination 'platform=iOS Simulator,name=iPhone 16'
```

See:
- `docs/ProductSpecification.md`
- `docs/BenchmarkHost.md`
- `PLAN.md`
- `AGENTS.md`
