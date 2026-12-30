#!/bin/zsh
set -euo pipefail

swift build
swift test
swiftlint --strict
swiftformat Sources Tests --lint
