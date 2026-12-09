#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
test -x bin/airpods-noise
test -d dist/AirPodsNoiseKey.app
mkdir -p dist/Raycast-AirPodsNoiseKey/bin
cp toggle-airpods-noise.sh install-raycast.sh README.md LICENSE THIRD_PARTY_NOTICES.md dist/Raycast-AirPodsNoiseKey/
cp bin/airpods-noise dist/Raycast-AirPodsNoiseKey/bin/
ditto -c -k --keepParent dist/AirPodsNoiseKey.app dist/AirPodsNoiseKey-macOS.zip
ditto -c -k --keepParent dist/Raycast-AirPodsNoiseKey dist/Raycast-AirPodsNoiseKey.zip
