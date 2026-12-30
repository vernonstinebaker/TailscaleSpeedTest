# Switch to Tailscale Exit Node Shortcut

A reusable iOS/iPadOS Shortcut that switches your device to a Tailscale exit node by machine name or Tailscale IP.

## Why This Shortcut Exists

- TailscaleSpeedTest **cannot** control Tailscale directly (no private APIs, per product constraints).
- Exit node switching is always performed through the official **Tailscale** app's Shortcut actions.
- The app's **Guided Batch Benchmark** (Benchmark tab) walks you through multiple nodes against the same fixed external target for apples-to-apples comparisons, records results in-app, and exports a CSV batch summary.
- This helper makes the switch step fast, repeatable, and scriptable.

## Official Tailscale Action

**Use Exit Node** (Tailscale category)

- Parameter: Exit Node — accepts the **machine name** or **Tailscale IP address** (text). In practice, passing the exact short hostname or display name avoids an interactive disambiguation menu.
- Sensitive action: on iOS you **must unlock the device**.
- Requires the exit node to already exist in your tailnet.
- Reference: [Tailscale macOS & iOS Shortcuts](https://tailscale.com/docs/features/mac-ios-shortcuts)

## Create the Helper Shortcut (2–3 minutes)

1. Open the **Shortcuts** app on your iPhone or iPad.
2. Tap **+** to create a new shortcut.
3. Name it **Switch Tailscale Exit Node** (matching the name configured in the app's Benchmark Options sheet).
4. Tap **Add Action**.
5. Search for **Tailscale** -> **Use Exit Node** and add it.
6. Tap the **Exit Node** field and choose **Shortcut Input** (or "Ask Each Time" for manual runs).
7. Add a **Wait** action set to 5–10 seconds immediately after so DNS, routes, and sockets stabilize.
8. (Optional) Add **Show Notification** titled `Tailscale` with body `Switched to [Exit Node]`.
9. (Optional) Add **Get Status** (Tailscale) to confirm the active exit node.
10. Tap **Done**.

### Make it receive input (for calling from the app or automations)

- Tap the **...** menu -> **Details**.
- Turn on **Receive [Text] from [Anywhere]**.
- The app's `ShortcutBatchOrchestrator` invokes your shortcut via `shortcuts://x-callback-url/run-shortcut`, passing the exit node's `displayName` as text input and returning to `tailscalespeedtest://batch/continue` (or `tailscalespeedtest://batch/error`).

## Using It with Guided Batch Benchmark

1. In TailscaleSpeedTest, open the **Benchmark** tab and tap **Benchmark All Exit Nodes**.
2. Choose **Switch Manually**.
3. For each node:
   - Note or copy the display name and (if present) Tailscale IP shown in the prompt.
   - Switch to that exit node in Tailscale (or run your helper shortcut).
   - Wait 5–10 seconds for the route to stabilize.
   - Return to TailscaleSpeedTest and tap **Benchmark This Node**.
4. After the final node completes, review the sortable comparison table and share the CSV summary.

## Building a Full Shortcut-Driven Batch Orchestrator (Advanced)

If you want a hands-off run (keeping the device unlocked):

1. Capture the original exit node with **Get Status**.
2. Loop with **Repeat with Each** over your node list.
3. For each node:
   - **Use Exit Node** (Tailscale) with `displayName` (preferred to avoid selection popups) or Tailscale IP.
   - **Wait** 10 seconds.
   - **Run Benchmark** (TailscaleSpeedTest) with `exitNodeIdentifier`, `sampleCount` (e.g., 3), and `timeout` (e.g., 30).
   - Record the returned `IntentBenchmarkOutput` fields (`averageDownloadMbps`, `averageUploadMbps`, `averageLatencyMs`, `successCount`, `nodeIdentifier`, `timestamp`).
4. Restore the original exit node with **Use Exit Node** or **Stop Using Exit Node**.

## Node Identity Cheat Sheet

| Purpose | Value to use | Where to get it in the app |
|---|---|---|
| Switching (`Use Exit Node`) | Display name (exact match) or Tailscale IP | Node list or detail view |
| `Run Benchmark` intent | Exit Node Identifier (stable ID; display name fallback supported) | Node detail view |

## Persistence & App Intents

Both the app and `RunBenchmarkIntent` share `exit_nodes.json` in the app's Documents directory and `SwiftDataResultsStore` for benchmark batches, so imported/manual nodes and recorded runs persist across launches and are visible to Shortcuts.

## Further Reading

- [Tailscale Shortcuts documentation](https://tailscale.com/docs/features/mac-ios-shortcuts)
- `docs/ProductSpecification.md` (FR6)
- `docs/BenchmarkHost.md`
- `README.md`
