#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p bin dist/AirPodsNoiseKey.app/Contents/MacOS
CACHE="$(mktemp -d)"
trap 'rm -rf "$CACHE"' EXIT
version=$(/usr/libexec/PlistBuddy -c 'Print CFBundleShortVersionString' Info.plist)
printf 'let noiseKeyVersion = "%s"\n' "$version" > "$CACHE/Version.swift"
for arch in arm64 x86_64; do
  swiftc -module-cache-path "$CACHE" -target "$arch-apple-macos14.0" Sources/Noise.swift Sources/Output.swift Sources/Bose.swift Sources/BoseNative.swift Sources/Feedback.swift Sources/Update.swift "$CACHE/Version.swift" Sources/CLI.swift -o "$CACHE/cli-$arch"
  swiftc -module-cache-path "$CACHE" -target "$arch-apple-macos14.0" Sources/Noise.swift Sources/Output.swift Sources/Bose.swift Sources/BoseNative.swift Sources/Feedback.swift Sources/Update.swift "$CACHE/Version.swift" Sources/App.swift -o "$CACHE/app-$arch"
done
lipo -create "$CACHE/cli-arm64" "$CACHE/cli-x86_64" -output bin/airpods-noise
lipo -create "$CACHE/app-arm64" "$CACHE/app-x86_64" -output dist/AirPodsNoiseKey.app/Contents/MacOS/AirPodsNoiseKey
mkdir -p "$CACHE/NoiseKey.iconset" dist/AirPodsNoiseKey.app/Contents/Resources dist/Raycast-AirPodsNoiseKey
swift -module-cache-path "$CACHE" assets/GenerateIcon.swift "$CACHE/NoiseKey.iconset"
python3 assets/make_icns.py "$CACHE/NoiseKey.iconset" dist/AirPodsNoiseKey.app/Contents/Resources/NoiseKey.icns
cp "$CACHE/NoiseKey.iconset/icon_128x128.png" dist/Raycast-AirPodsNoiseKey/noise-key.png
cp Info.plist dist/AirPodsNoiseKey.app/Contents/Info.plist
cp THIRD_PARTY_NOTICES.md dist/AirPodsNoiseKey.app/Contents/Resources/
codesign --force --sign - bin/airpods-noise
codesign --force --sign - dist/AirPodsNoiseKey.app
