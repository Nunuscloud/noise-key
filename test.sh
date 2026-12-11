#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
swiftc -module-cache-path "$tmp" Sources/Noise.swift Sources/Output.swift Sources/Bose.swift Sources/BoseNative.swift Sources/Update.swift Sources/Feedback.swift Tests/BoseTests.swift -o "$tmp/tests"
"$tmp/tests"
for f in Noise.swift Output.swift BoseNative.swift; do
  cmp -s "Sources/$f" "extension/swift/Sources/NoiseKey/$f" || { echo "extension/swift/Sources/NoiseKey/$f differs from Sources/$f" >&2; exit 1; }
done
