# TailscaleSpeedTest

TailscaleSpeedTest is a planned SwiftUI utility for iPhone and iPad that benchmarks Tailscale exit nodes and compares their performance over time.

This repository is intentionally scaffolded around:
- a Swift Package Manager core for testable domain logic
- a Swift Package Manager benchmark-service executable for the fixed external target
- an Xcode/XcodeGen application shell for SwiftUI, App Intents, and device testing
- a detailed product specification and TDD-first implementation plan

## Shortcut Flow

TailscaleSpeedTest relies on Tailscale's own Shortcut actions for exit-node switching. The reference Shortcut flow is:

1. **Switch node**: Tailscale Shortcut action "Connect to exit node" with a specific node identifier
2. **Wait**: Shortcut `Wait` action (recommended: 10 seconds for route propagation)
3. **Benchmark**: Run this app's "Run Benchmark" intent with the same exit-node identifier
4. **Repeat**: Loop through nodes to compare, collecting results via Intent output

### Creating the Shortcut

1. Open the Shortcuts app on your iPhone or iPad
2. Tap `+` to create a new personal automation or shortcut
3. Add a "Connect to exit node" action from the Tailscale app
4. Set the exit node identifier (use the Tailscale API device ID or hostname)
5. Add a `Wait` action with a duration of 10 seconds
6. Add a "Run Benchmark" action from TailscaleSpeedTest
7. Set `exitNodeIdentifier` to match step 3, `sampleCount` to 3, `timeout` to 30
8. Add a "Save result" action or append the output to a Notes file
9. Optionally add a second `Wait` (5 seconds) and repeat from step 3 with a different node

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
