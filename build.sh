#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p bin dist/AirPodsNoiseKey.app/Contents/MacOS
CACHE="$(mktemp -d)"
trap 'rm -rf "$CACHE"' EXIT
for arch in arm64 x86_64; do
  swiftc -module-cache-path "$CACHE" -target "$arch-apple-macos14.0" Sources/Noise.swift Sources/Bose.swift Sources/Feedback.swift Sources/CLI.swift -o "$CACHE/cli-$arch"
  swiftc -module-cache-path "$CACHE" -target "$arch-apple-macos14.0" Sources/Noise.swift Sources/Bose.swift Sources/Feedback.swift Sources/App.swift -o "$CACHE/app-$arch"
done
lipo -create "$CACHE/cli-arm64" "$CACHE/cli-x86_64" -output bin/airpods-noise
lipo -create "$CACHE/app-arm64" "$CACHE/app-x86_64" -output dist/AirPodsNoiseKey.app/Contents/MacOS/AirPodsNoiseKey
cp Info.plist dist/AirPodsNoiseKey.app/Contents/Info.plist
codesign --force --sign - bin/airpods-noise
codesign --force --sign - dist/AirPodsNoiseKey.app
