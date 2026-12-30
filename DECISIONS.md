# DECISIONS.md

Architectural and product decisions made during modernization.

## DEC-001 — Preserve bundle identifier and Keychain service name
- **Decision:** Keep `PRODUCT_BUNDLE_IDENTIFIER = plus.agility.TailscaleSpeedTest` and `KeychainCredentialStore` default service `"com.tailscale-speed-test.credentials"`.
- **Rationale:** Changing either would break existing device installations, provisioning profiles, and stored user Keychain credentials.

## DEC-002 — Keep `TailscaleSpeedTestBenchmarkService` in SwiftPM root package
- **Decision:** Retain `Package.swift` structure with `TailscaleSpeedTestCore` (Foundation-only) and `TailscaleSpeedTestBenchmarkService` (Hummingbird).
- **Rationale:** Preserves compatibility with `deployment/Dockerfile.build` and `deployment/deploy-benchmark.sh` without breaking external build paths.

## DEC-003 — Exclude benchmark target host generically (no hardcoded personal hostname)
- **Decision:** Change `BatchBenchmarkRunner`'s default `excludedHostnames` from a hardcoded personal hostname to `[]`, and automatically exclude any exit node whose `tailscaleIP`, `displayName`, or `tailscaleDeviceName` matches the configured benchmark target URL's host.
- **Rationale:** Removes private hostname leakage from public source while enforcing the product invariant that a colocated benchmark host is not benchmarked against itself.

## DEC-004 — Preserve manual exit nodes during API import
- **Decision:** `ExitNodeImportService.importAndMerge` replaces/prunes only `.imported` nodes and keeps `.manual` nodes intact (including when a manual node shares the same identifier as an imported device).
- **Rationale:** Matches `PLAN.md` §2.3 and `docs/ProductSpecification.md` FR2 so manual overrides are never silently wiped by an API refresh.

## DEC-005 — Keep parallel sample measurement (latency/download/upload) with honest documentation
- **Decision:** Retain the `TaskGroup` parallel measurement structure in `URLSessionBenchmarkRunner` (as previously chosen for speed and relative comparison), while fixing timeout propagation, monotonic timing, cancellation, host matching, and chunked upload file generation.
- **Rationale:** Preserves prior user choice and relative comparison semantics while honestly documenting in `README.md` that latency is measured under concurrent transfer load.

## DEC-006 — Default public examples to `example.com` and `speed.cloudflare.com`
- **Decision:** Use `https://speed.cloudflare.com` as the app's runtime default benchmark target (matching `UserDefaults.benchmarkServerURL`), and use `benchmark.example.com` / `exit-node-a` / `exit-node-b` in docs, deployment templates, and test fixtures.
- **Rationale:** Prevents exposing personal hostnames or infrastructure domains in a public portfolio repository.

## DEC-007 — Synthetic golden fixture launch argument for UI tests and screenshots
- **Decision:** Support an explicit `--demo-fixtures` launch argument using in-memory repositories/stores populated with synthetic exit nodes and benchmark batches.
- **Rationale:** Allows comprehensive Simulator UI testing and Light/Dark screenshot capture on the remote desktop Mac without exposing real tailnet data or mutating persisted user storage.

## DEC-008 — Keep `NavigationUITests` as XCTest
- **Decision:** Migrate `BenchmarkExporterTests` and `AppViewModelTests` to Swift Testing (`@Suite`, `@Test`, `#expect`), while keeping `NavigationUITests` on XCTest/XCUIAutomation.
- **Rationale:** Swift Testing does not support `XCUIApplication` UI automation (per Apple's `modernize-tests` guidance).
