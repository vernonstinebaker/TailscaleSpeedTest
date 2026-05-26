# Switch to Tailscale Exit Node Shortcut

A reusable iOS/iPadOS Shortcut that switches your device to a Tailscale exit node by name or Tailscale IP. This is the direct equivalent of the `tailscale set --exit-node <ip>` step in the [Deno vpnspeedtest script](https://github.com/example/Deno/vpnspeedtest) (vpnspeedtest.ts in the sibling Deno/vpnspeedtest directory) — the reference implementation for desktop Tailscale exit node benchmarking.

## Why This Shortcut Exists

- The TailscaleSpeedTest iOS app **cannot** control Tailscale (no private APIs, per product constraints).
- Exit node switching is always performed through the official **Tailscale** app's Shortcut actions.
- The app's **Guided Batch Benchmark** (Benchmark tab) is the primary in-app parallel to the Deno script: it walks you through multiple nodes using the **same fixed external target** for fair comparison, records results in-app, and lets you share a batch summary.
- This helper makes the "switch" step in the guided flow (or any automation) fast, repeatable, and scriptable.

## Official Tailscale Action

**Use Exit Node** (Tailscale category)

- Parameter: Exit Node — accepts the **machine name** or **Tailscale IP address** (text).
- Sensitive action: on iOS you **must unlock the device**.
- Requires the exit node to already exist in your tailnet.
- See the full reference: [Tailscale macOS & iOS Shortcuts](https://tailscale.com/docs/features/mac-ios-shortcuts)

This matches the Deno script's preference for using the Tailscale IP for stable switching.

## Create the Helper Shortcut (2–3 minutes)

1. Open the **Shortcuts** app on your iPhone or iPad.
2. Tap **+** to create a new shortcut.
3. Tap the title field and name it **Switch to Tailscale Exit Node**.
4. Tap **Add Action**.
5. Search for **Tailscale** → **Use Exit Node** and add it.
6. Configure the action:
   - Tap the **Exit Node** field → choose **Shortcut Input** (or "Ask Each Time" for manual runs).
7. (Strongly recommended) Add a **Wait** action set to 5–10 seconds immediately after. This gives the network stack time to stabilize (Deno uses 5 s + connectivity polling; the app documents the same 5–10 s window).
8. (Optional) Add a **Show Notification** titled "Tailscale" with body "Switched to [Exit Node]" (insert the variable).
9. (Optional) Add **Get Status** (Tailscale) and use the **Exit Node Name** result for confirmation or logging.
10. Tap **Done**.

### Make it receive input (for calling from other shortcuts or automations)

- Tap the **...** menu (top right) → **Details**.
- Turn on **"Receive [Text] from [Anywhere]"** (or specific sources).
- Now other shortcuts, personal automations, or the Share Sheet can pass a name/IP directly to this helper.

### Quick "ask me" variant (great for Guided Batch)

- Insert **Ask for Text** as the very first action: prompt = "Exit node name or Tailscale IP (copy from app)".
- Feed the result into **Use Exit Node**.
- Add the Wait and notification.
- Add the finished shortcut to your Home Screen, Back Tap, or Control Center for one-tap access.

## How to Use It with the App's Guided Batch Benchmark

1. In TailscaleSpeedTest, go to the **Benchmark** tab and start a Guided Batch (select nodes, sample count, etc.). It uses a fixed external target (`benchmark.example.com`) by default — exactly like the Deno script's `--fixed` mode.
2. For each node the app prompts you to test:
   - Note the display name and (if present) the Tailscale IP shown in the prompt.
   - Run your **Switch to Tailscale Exit Node** shortcut (paste or speak the IP/name).
   - Wait for the notification or the Wait to finish.
   - Return to TailscaleSpeedTest and tap **Benchmark This Node**.
3. The app measures download, upload, and latency (multiple samples if configured), records the run, and moves to the next node.
4. At the end you get a shareable batch summary — the iOS equivalent of the Deno script's results table + history.txt append.

This gives you the full apples-to-apples multi-node comparison experience with a nice UI and persistent history inside the app.

## Building a Full Shortcut-Driven Batch Orchestrator (Advanced)

If you want a completely hands-off run (device stays unlocked the whole time), you can build a larger shortcut that never opens the SpeedTest app UI:

- Capture original exit node with **Get Status**.
- Use **Repeat with Each** (or Choose from Menu for 3–5 nodes) over your curated list.
- For each entry you need:
  - `switchTarget` — IP or name for **Use Exit Node** (prefer IP, like Deno).
  - `benchmarkID` — the exact **Exit Node Identifier** string from the SpeedTest app's node detail view (this is the stable ID the `Run Benchmark` intent requires; it is usually the Tailscale API device ID for imported nodes).
- Inside the loop:
  1. **Use Exit Node** (Tailscale) with `switchTarget`.
  2. **Wait** 10 seconds.
  3. **Run Benchmark** (TailscaleSpeedTest) — pass `exitNodeIdentifier` = `benchmarkID`, `sampleCount` = 3 or 5, `timeout` = 30.
  4. The action returns an **IntentBenchmarkOutput** object with `averageDownloadMbps`, `averageUploadMbps`, `averageLatencyMs`, `successCount`, `nodeIdentifier`, `timestamp`, etc.
  5. Append the values + node name to a Note, a Numbers spreadsheet, a JSON file, or a Data Jar, etc.
- After the loop (in a `Finally` or after the Repeat), optionally restore the original exit node with another **Use Exit Node** or **Stop Using Exit Node**.

**Tips**
- Test with a single node first.
- The app's `Run Benchmark` intent always uses the fixed external target configured in the app for that run — perfect for comparison.
- All nodes you reference must already exist in the SpeedTest app's list (via Tailscale API import or manual entry).
- Device unlock is required for every sensitive Tailscale action and for the app intent when it performs network work.

## Node Identity Cheat Sheet

| Purpose              | Value to use                          | Where to get it in the app                  |
|----------------------|---------------------------------------|---------------------------------------------|
| Switching            | Tailscale IP (preferred) or name     | Node list or detail (IP column if stored)   |
| Run Benchmark intent | Exit Node Identifier (stable ID)     | Node detail view (the identifier field)     |

When you import nodes via the app's credential settings, the stable identifier is the `nodeId` or `id` from the Tailscale Admin API (`/api/v2/devices`). This is what the intent and `RunBenchmarkUseCase` use for lookup.

## Relation to Deno vpnspeedtest

The Deno script (vpnspeedtest.ts):

- Discovers exit nodes via `tailscale status --json` (peers with `ExitNodeOption`).
- Switches with `tailscale set --exit-node <ip>`.
- Waits 5 s + polls connectivity (ping 1.1.1.1 + google.com).
- Runs `speedtest` CLI (optionally locked to one server ID for `--fixed` comparisons).
- Restores the original exit node on exit.
- Writes 

### 4. Persistent Storage for App Intents
* **Problem**: The application previously used an `InMemoryExitNodeRepository` for exit nodes in both the main app and `IntentDependencies` (used by App Intents). This had two fatal bugs:
  1. All imported/manual exit nodes were lost when the app was closed or restarted.
  2. The App Intents extension runs in a separate execution context, so its in-memory repository was completely empty. Whenever a Shortcut called the `Run Benchmark` intent, it would fail with `RunBenchmarkError.nodeNotFound`.
* **Fix**: Migrated both `TailscaleSpeedTestApp` and `IntentDependencies` to the persistent `JSONFileExitNodeRepository` pointing to the same shared document path (`exit_nodes.json`). Now, all imported nodes persist across app restarts and are fully accessible by App Intents when triggered from Shortcuts!

### 5. Automatic Matching of Exit Nodes (No Selection Prompt)
* **Problem**: The app previously passed the node's **Tailscale IP address** as text input to your shortcut. While the IP is unique, the official Tailscale "Use exit node" Shortcut action expects the node's **hostname or display name** (e.g., `exit-node-1`, `exit-node-4`, `exit-node-5`). Because it was passed an IP address it could not match in the exit node list, it prompted you with a popup menu asking "Which exit node would you like to use?".
* **Fix**: Modified `ShortcutBatchOrchestrator` to pass the exit node's `displayName` (e.g. `exit-node-1` or `exit-node-4`) instead of its IP. When passed the exact name of the exit node, the Tailscale Shortcut action matches it automatically and switches immediately without displaying a popup!

---to-apples" guarantee the Deno `--fixed` flag provides.

## Further Reading

- Official Tailscale Shortcuts documentation (required unlock on iOS, full action list): https://tailscale.com/docs/features/mac-ios-shortcuts
- TailscaleSpeedTest README (Shortcut Flow, stabilization contract, result handoff from the intent)
- `docs/ProductSpecification.md` (FR6, Shortcut-orchestrated run scenarios)
- `PLAN.md` (Phase 4 & 6 — App Intent contract and end-to-end automation flow)
- The Deno reference: `vpnspeedtest.ts` in the sibling Deno/vpnspeedtest directory

With this helper (and the guided batch already in the app), you have a complete, supported path on iOS/iPadOS that parallels the desktop Deno workflow without ever using private APIs.