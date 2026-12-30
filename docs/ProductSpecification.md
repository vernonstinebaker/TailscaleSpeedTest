# Product Specification

## Overview

TailscaleSpeedTest is an iOS/iPadOS utility for measuring and comparing Tailscale exit node performance. The app is designed for users who want a repeatable, visible workflow for testing throughput and latency across multiple exit nodes from a mobile device.

The product does not try to replace Tailscale, automate unsupported device behavior, or replicate a desktop shell script line-for-line. Instead, it combines:
- supported Tailscale Shortcut actions for exit-node switching
- app-owned benchmarking logic for measurement and reporting
- Tailscale API-based exit-node discovery and metadata import
- a dedicated public benchmark service used as the default fixed external target

## Goals

- Let a user maintain a list of exit nodes to test.
- Let a user run one or more benchmark samples per node.
- Let a user compare nodes using the same benchmark target for apples-to-apples results.
- Let a user use Shortcuts to orchestrate an end-to-end test flow.
- Preserve historical benchmark runs for later comparison.

## Non-Goals

- Becoming a generic VPN management app
- Controlling Tailscale through private APIs
- Automatically discovering every possible network state on-device without user involvement
- Guaranteeing lab-grade throughput measurements

## User Personas

### Persona 1: Personal tailnet operator
- manages their own Tailscale tailnet
- wants quick comparisons across a handful of trusted exit nodes
- is comfortable creating a Shortcut

### Persona 2: Mobile troubleshooter
- uses iPhone or iPad to validate performance from different regions
- wants stored benchmark history and easy re-runs

## Key Capabilities

- Tailscale API-based exit-node discovery
- manual exit-node list fallback and override
- fixed external-target benchmark mode
- dynamic-target benchmark mode
- optional diagnostic node-local benchmark mode
- single-run and multi-sample benchmarking
- results history and comparison UI
- App Intent entry points for Shortcut integration
- deployable benchmark-host package behind Caddy

## System Context

### External dependencies

- Tailscale iOS/iPadOS app
- Apple Shortcuts
- Apple App Intents framework
- URLSession and Network framework
- Tailscale admin API
- dedicated benchmark host such as `benchmark.example.com` (or `https://speed.cloudflare.com` by default)

### Internal components

- core domain models
- exit-node repository
- benchmark runner
- benchmark host package
- results persistence
- SwiftUI presentation layer
- App Intents layer

## Functional Requirements

### FR1. Manage exit nodes manually

The app must allow users to create, edit, delete, and list exit nodes manually.

Each node should support:
- display name
- Tailscale node identifier or device name
- optional Tailscale IP
- optional region or note
- source metadata indicating manual entry or imported origin

### FR2. Tailscale API-based exit-node discovery

The app must support importing device metadata from the Tailscale API when the user provides valid credentials.

For this personal-use product, the Tailscale API is the primary exit-node discovery mechanism.

The app supports two authentication approaches:
- **Legacy API key** (`tskey-api-*`): broad full-access token, expires every 90 days, requires manual rotation
- **OAuth client (recommended)**: scoped trust credential that never expires, uses minimal scopes (`devices:core:read` + `devices:routes:read`) for read-only device and route access

For OAuth clients, the app exchanges the client ID and client secret at `POST /api/v2/oauth/token` for a short-lived access token, caches it, and auto-refreshes on expiry or 401. The client secret must be stored in the system Keychain.

OAuth clients are preferred because:
- fine-grained scoping limits blast radius if the credential is compromised
- the client secret does not expire, eliminating the 90-day rotation problem
- access tokens are short-lived (typically 1 hour) and transparently refreshed

The app must still allow manual node entry as a fallback when API metadata is incomplete, ambiguous, or temporarily unavailable.

### FR3. Configure benchmarks

The app must support:
- selecting one or more nodes to test
- sample count per node
- timeout settings
- fixed external-target mode
- dynamic-target mode
- optional node-local diagnostic mode

For fixed external-target mode, the app must support excluding the benchmark host from the measured exit-node set when that host is also one of the available exit nodes.

### FR4. Measure performance

The app must record:
- download throughput
- upload throughput
- latency
- timestamp
- benchmark target details
- node identity
- sample-level success or failure

When the configured fixed target is hosted on one of the available exit nodes, the app must prevent self-targeted comparison runs for that node or require an alternate target.

### FR5. Persist results

The app must persist benchmark runs locally and display historical results.

### FR6. Support Shortcut-driven orchestration

The app must expose App Intents that can be invoked by Shortcuts after Tailscale has switched the active exit node.

The app must assume exit-node switching itself is performed outside the app through Tailscale Shortcut actions.

### FR7. Present results clearly

The app must let a user:
- review current run results
- compare nodes within a run
- compare historical runs

### FR8. Provide a dedicated benchmark host

The repository must include a deployable benchmark-service package that can sit behind Caddy on a public domain such as `benchmark.example.com`.

The service must support:
- a small latency endpoint
- large deterministic download responses
- upload sink behavior
- cache-control behavior suitable for benchmarking

## Behavioral Requirements In BDD Form

### Feature: Manual exit-node management

Scenario: Add a valid manual exit node
Given the user is on the exit-node list screen
When the user enters a display name and a valid node identifier
Then the app saves the node
And the node appears in the list

Scenario: Reject a duplicate manual exit node
Given an exit node already exists with the same identifier
When the user attempts to save another node with that identifier
Then the app rejects the save
And the app explains that duplicate node identifiers are not allowed

Scenario: Edit manual metadata
Given an existing manual exit node
When the user changes its display name or note
Then the updated metadata is persisted
And future result views show the updated display name

### Feature: Tailscale API-based exit-node discovery

Scenario: Import nodes successfully
Given the user has provided valid Tailscale API credentials
And the API returns devices with enough metadata to identify candidate exit nodes
When the user triggers an import
Then the app maps those devices into imported exit nodes
And imported nodes are visible in the list

Scenario: API metadata is insufficient for one or more nodes
Given the user has configured API access
And the API response lacks reliable exit-node identification data for at least one device
When the user opens the import flow
Then the app imports the devices it can classify with confidence
And the app explains that manual node entry remains supported for unresolved devices

Scenario: API access is unavailable
Given the user has not configured API access
When the user opens the import flow
Then the app explains that API-backed discovery is unavailable until credentials are configured
And the app still allows manual node entry

### Feature: Benchmark configuration

Scenario: Configure a fixed external-target comparison run
Given the user selects multiple exit nodes
When the user enables fixed external-target mode and chooses a target
Then every benchmark in that run uses the same target definition
And the run metadata records the fixed target

Scenario: Exclude the benchmark host from a fixed-target run when it is also an exit node
Given the configured fixed target is hosted on `exit-node-a`
And `exit-node-a` is also an available exit node
When the user configures a fixed external-target comparison run against `benchmark.example.com`
Then the app excludes `exit-node-a` from that run
Or requires a second target host for measuring `exit-node-a`

Scenario: Configure sample count
Given the benchmark settings screen
When the user selects a sample count greater than one
Then the benchmark runner records multiple samples per node
And the results view shows aggregate values for the run

Scenario: Configure a node-local diagnostic run
Given the selected exit nodes expose an app-supported diagnostic endpoint
When the user enables node-local diagnostic mode
Then the benchmark runner targets each selected node’s diagnostic endpoint
And the app clearly distinguishes the run from external-target comparisons

### Feature: Dedicated benchmark host

Scenario: Use a dedicated public benchmark host
Given the repository includes the benchmark-service package
And the service is deployed behind Caddy at `benchmark.example.com`
When the app runs a fixed external-target benchmark
Then the benchmark target uses the dedicated host endpoints
And cache-busting behavior prevents stale or cached responses from skewing measurements

### Feature: Shortcut-orchestrated run

Scenario: Run a benchmark after a Shortcut switches exit node
Given a Shortcut has switched Tailscale to a target exit node
And the app is invoked through an App Intent with that node’s identifier
When the app begins the benchmark
Then the run is associated with the provided node identifier
And the app returns a structured result to the Shortcut

Scenario: Tailscale state does not match the requested node
Given a Shortcut invokes the app with a requested node identifier
When the app’s available state verification indicates a mismatch or uncertainty
Then the app flags the run as unverified
And the result clearly indicates the uncertainty

### Feature: Measurement failure handling

Scenario: One sample fails within a multi-sample run
Given the app is configured for three samples
When one sample times out and two succeed
Then the app stores the failed sample
And the aggregate marks the run as partially successful

Scenario: All samples fail
Given the benchmark target is unreachable
When the app attempts the run
Then the app stores the failure outcome
And the app presents a useful error state without crashing

### Feature: Historical comparison

Scenario: View past results for one node
Given benchmark history exists for a node
When the user opens that node’s detail view
Then the app shows prior runs ordered by timestamp
And each run indicates benchmark mode and target

## Data Model Requirements

### ExitNode
- stable identifier
- display name
- optional Tailscale IP
- optional device name
- optional region
- source
- creation and update timestamps

### BenchmarkConfiguration
- target strategy
- sample count
- timeout
- optional notes
- explicit benchmark mode metadata that distinguishes external-target and node-local diagnostic runs
- optional target-host exclusion metadata when the fixed target is colocated with an exit node

### BenchmarkSample
- node identifier
- target identifier
- start time
- end time
- latency
- download throughput
- upload throughput
- success or structured failure

### BenchmarkRun
- run identifier
- configuration
- samples
- aggregate metrics
- verification state

### BenchmarkHost
- public base URL
- supported endpoints
- deployment role
- relationship to known exit nodes if colocated

## Quality Attributes

### Reliability
- partial failures must be stored, not discarded
- results should remain readable after app relaunch
- benchmark-host responses must avoid caching artifacts

### Testability
- core logic must be executable under SwiftPM tests
- app-specific orchestration must be isolated behind protocols

### Maintainability
- Tailscale API integration must remain replaceable
- UI state logic must be testable independently from views

### Privacy and Security
- Tailscale API credentials must use secure platform storage (Keychain)
- OAuth client credentials (client ID + client secret) are preferred over full-access API keys
- OAuth scopes should be limited to `devices:core:read` and `devices:routes:read` — the minimum needed for exit-node discovery
- Short-lived access tokens (obtained via OAuth token exchange) should be cached in memory, not persisted to disk
- benchmark history remains local by default

## Risks And Mitigations

### Risk: Tailscale API may not provide ideal exit-node metadata
Mitigation:
- keep manual node entry as a first-class fallback workflow
- isolate API mapping logic behind import seams

### Risk: Mobile benchmarking is noisy
Mitigation:
- make fixed external-target mode the default comparison mode
- support multiple samples and median display

### Risk: The benchmark host is also an exit node
Mitigation:
- exclude that node from any run using its colocated public host as the fixed target
- support a second benchmark host for measuring the colocated node

### Risk: Shortcut orchestration may require device unlock and foreground interaction
Mitigation:
- document the operational constraints clearly
- treat background automation as best effort, not guaranteed

## Acceptance Criteria

- a user can add exit nodes manually and persist them
- a user can import exit nodes from the Tailscale API
- a user can run benchmarks and view results for each node
- a user can compare nodes within a fixed external-target run
- a Shortcut can invoke the app to run a benchmark for a selected node
- the app remains usable with manual entries if API metadata is incomplete or unavailable
- the repository includes a benchmark-service package suitable for deployment behind Caddy

## Release Milestones

### MVP
- Tailscale API-based exit-node discovery
- manual node list
- fixed external-target and dynamic-target benchmark modes
- local persistence
- results history
- one App Intent for running a benchmark
- benchmark-service package deployed to one fixed public host

### Post-MVP
- optional node-local diagnostic mode
- richer charts and comparison views
- export and sharing options
