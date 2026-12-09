#!/bin/bash
# @raycast.schemaVersion 1
# @raycast.title Toggle AirPods Noise Cancellation
# @raycast.mode compact
# @raycast.icon 🎧
# @raycast.packageName AirPods Noise Key
# @raycast.description Toggle Noise Cancellation and Off on connected AirPods.

set -euo pipefail
cd "$(dirname "$0")"
exec ./bin/airpods-noise
