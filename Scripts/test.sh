#!/bin/zsh
set -euo pipefail

swift build
swift test
swiftformat --lint .
swiftlint --strict
periphery scan --skip-build
