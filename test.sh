#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
swiftc -module-cache-path "$tmp" Sources/Noise.swift Sources/Bose.swift Sources/BoseNative.swift Sources/Update.swift Tests/BoseTests.swift -o "$tmp/tests"
"$tmp/tests"
