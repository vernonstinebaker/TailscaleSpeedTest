#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT_DIR"

TMP_CFG="$(mktemp /tmp/tst-periphery.XXXXXX.yml)"
trap 'rm -f "$TMP_CFG"' EXIT

cat > "$TMP_CFG" <<'YAML'
retain_public: true
retain_codable_properties: true
retain_assign_only_properties: true
external_encodable_protocols:
  - Swift.Codable
  - Swift.Encodable
  - Swift.Decodable
report_exclude:
  - "**/Tests/**"
  - "**/*.xcodeproj/**"
YAML

echo "Building SwiftPM index store..."
swift build

echo "Running Periphery scan on SwiftPM targets..."
periphery scan \
  --config "$TMP_CFG" \
  --skip-build \
  --index-store-path "$ROOT_DIR/.build/out/Index.noindex/DataStore" \
  --project "$ROOT_DIR" || periphery scan --config "$TMP_CFG"
