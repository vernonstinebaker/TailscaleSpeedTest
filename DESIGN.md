# DESIGN.md

Visual and interaction design system for **TailscaleSpeedTest** (iOS & iPadOS).

## Identity & Mood

TailscaleSpeedTest is a precision network utility for iPhone and iPad. Its visual identity draws from clean instrument gauges and modern Apple system utilities — calm, legible, high-contrast, and focused on comparable measurements without decorative clutter.

- **App Icon:** Full-bleed midnight-indigo to slate-navy canvas with a luminous cyan-teal-to-sky-blue speedometer arc, five connected mesh nodes radiating from a central hub, and a tapered ice-white/amber velocity needle. No text, no baked-in rounded corners, no alpha channel.
- **Accent Palette:**
  - Primary Accent: Teal-cyan (`#0D9488` in Light mode for WCAG AA contrast on white; `#2DD4BF` in Dark mode on deep slate/black).
  - Download Throughput: Sky/Blue (`#0284C7` Light / `#38BDF8` Dark).
  - Upload Throughput: Emerald (`#059669` Light / `#34D399` Dark).
  - Latency: Amber (`#D97706` Light / `#FBBF24` Dark).
  - Destructive / Failure: System Red.
- **Light & Dark Appearances:** Both appearances use native semantic system backgrounds (`systemGroupedBackground`, `secondarySystemGroupedBackground`, `label`, `secondaryLabel`) paired with tuned Light/Dark accents so contrast remains >= 4.5:1 for primary and secondary text.

## Typography & Numerals

- Standard SF Pro dynamic type hierarchy (`.largeTitle`, `.title2`, `.headline`, `.subheadline`, `.caption`) — scales cleanly with Dynamic Type.
- Every numeric metric (Mbps, ms, sample counts, CV %, ranges, progress fractions, version numbers) uses `.monospacedDigit()` so tables and live readouts align vertically without jitter.
- Identifiers and IPs use monospaced caption/footnote styling with `.lineLimit(1)` / `.truncationMode(.middle)` and text selection on detail rows.

## Layout & Navigation

- **3-tab native architecture (`TabView`):**
  1. **Nodes** — exit-node inventory (API-imported + manual fallback/overrides), search, add/edit/delete manual nodes, swipe actions, pull-to-refresh, Settings toolbar button.
  2. **Benchmark** — target summary card, sample count & timeout controls, batch trigger (Manual Guided or Shortcuts orchestration), active automated batch progress, comparison table, CSV share.
  3. **History** — searchable list of completed batches, collapsible horizontal-scroll summary table, run detail with Swift Charts throughput & latency visualizations, CSV export.
- **iPad & Large Screens:** Full orientation support, horizontal-scroll tables when compact, native `ShareLink` / popover-safe sharing, single `NavigationStack` per tab (no nested stacks).
- **Forms & Sheets:** Clean grouped inset lists, explicit **Save** / **Cancel** semantics (Cancel discards edits), shared credential form fields across Onboarding and Settings.

## States & Craft

- **First Launch / Onboarding:** Explains API-first discovery vs. manual mode and lets users either configure Tailscale credentials or tap **Skip for Now** to work manually right away.
- **Empty States:** Native `ContentUnavailableView` with clear SF Symbol, headline, explanation, and a direct primary action button (e.g., Add Manual Node, Open Settings).
- **Loading States:** Non-jarring progress cards respecting `accessibilityReduceMotion`; inline banner feedback auto-dismissed safely via `.task(id:)`.
- **Offline / Error States:** Inline error banners/alerts with OK dismissal and explicit Retry/Skip controls in guided benchmarks; Keychain and persistence errors surfaced clearly.
- **Motion:** Subtle, purposeful transitions gated by `@Environment(\.accessibilityReduceMotion)` (skip slide/scale transitions when Reduce Motion is enabled).
- **Accessibility:** Explicit VoiceOver labels, hints, and values on icon-only toolbar buttons, sortable column headers, metric rows, and charts (`accessibilityLabel` / `accessibilityValue`).
