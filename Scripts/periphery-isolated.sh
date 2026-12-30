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

if [ -d "$ROOT_DIR/.build/out/v5/records" ]; then
  INDEX_STORE="$ROOT_DIR/.build/out"
elif [ -d "$ROOT_DIR/.build/debug/index/store" ]; then
  INDEX_STORE="$ROOT_DIR/.build/debug/index/store"
else
  echo "Error: Could not locate SwiftPM index store under $ROOT_DIR/.build" >&2
  exit 1
fi

echo "Running Periphery scan on SwiftPM targets using $INDEX_STORE..."
periphery scan \
  --config "$TMP_CFG" \
  --skip-build \
  --index-store-path "$INDEX_STORE" \
  --disable-update-check \
  --strict
