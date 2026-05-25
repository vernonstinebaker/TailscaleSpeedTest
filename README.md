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
2. **Wait**: Shortcut `Wait` action (recommended: 5-10 seconds for route propagation)
3. **Benchmark**: Run this app's "Run Benchmark" intent with the same exit-node identifier
4. **Repeat**: Loop through nodes to compare, collecting results via Intent output

### Node Identity Mapping

Exit nodes imported from the Tailscale API use the device ID (`device.id`) as the `ExitNodeIdentifier`. When Shortcuts switches to a node, the identifier visible in the Tailscale Shortcut action may differ from the API device ID. The user must ensure the Shortcut passes the identifier that matches the app's repository.

### Stabilization Contract

After the Tailscale Shortcut action switches exit nodes, the network stack needs time to stabilize before benchmarking. The Shortcut should wait at least 5 seconds (recommended: 10 seconds) before invoking the benchmark intent. This wait allows DNS, routing tables, and TCP connections to settle through the new exit node.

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

See:
- `docs/ProductSpecification.md`
- `docs/BenchmarkHost.md`
- `PLAN.md`
- `AGENTS.md`
