# TailscaleSpeedTest

TailscaleSpeedTest is a planned SwiftUI utility for iPhone and iPad that benchmarks Tailscale exit nodes and compares their performance over time.

This repository is intentionally scaffolded around:
- a Swift Package Manager core for testable domain logic
- a Swift Package Manager benchmark-service executable for the fixed external target
- an Xcode/XcodeGen application shell for SwiftUI, App Intents, and device testing
- a detailed product specification and TDD-first implementation plan

See:
- `docs/ProductSpecification.md`
- `docs/BenchmarkHost.md`
- `PLAN.md`
- `AGENTS.md`
