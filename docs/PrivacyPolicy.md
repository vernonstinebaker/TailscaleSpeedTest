# Privacy Policy

**Effective date:** 2026-05-26

## Overview

TailscaleSpeedTest is a personal-use network benchmarking utility. It does not collect, transmit, or share personal data with third parties. All data remains on your device unless you explicitly choose to export or share it.

## Data We Collect

### Tailscale Device Metadata
When you import your tailnet’s exit nodes via the Tailscale API, the app stores:
- Device names, Tailscale IPs, and route information
- This data is used solely to populate the node list and determine which devices are exit-node candidates

### Benchmark Results
The app records download/upload speeds, latency, and timestamps for each benchmark run:
- Stored locally in SwiftData (on-device database)
- Used to display historical results and comparisons within the app

### Credentials
OAuth client credentials or API keys are stored in the iOS Keychain (with optional iCloud Keychain sync):
- Never transmitted to any server other than the official Tailscale API (`api.tailscale.com`)
- You can delete them at any time from the app’s settings

## Data We Do NOT Collect

- Location data
- Contacts
- Photos or camera
- Microphone
- Health or fitness data
- Financial information
- Browsing or search history
- Advertising identifiers
- Cross-app tracking data

## Data Sharing

No data is sold, rented, or shared with third parties. Network requests are made only to:
- `api.tailscale.com` (Tailscale API, for device discovery)
- `speed.cloudflare.com` (default benchmark target, if configured)
- Your configured custom benchmark host (for example `benchmark.example.com`, if configured)

## Data Retention and Deletion

- Benchmark results remain on your device until you delete them within the app
- Tailscale node metadata is refreshed on each import and can be cleared by removing credentials
- Credentials can be deleted from the app’s settings at any time

## Children

This app is not directed to children under 13 and does not knowingly collect data from children.

## Changes

If this policy changes, the effective date above will be updated.

## Contact

For privacy questions, contact the developer through the App Store listing or project repository.
