#!/bin/bash
# @raycast.schemaVersion 1
# @raycast.title Toggle Headphone Noise Cancellation
# @raycast.mode compact
# @raycast.icon noise-key.png
# @raycast.packageName Noise Key
# @raycast.description Toggle ANC on compatible AirPods or Bose headphones.

set -euo pipefail
cd "$(dirname "$0")"
exec ./bin/airpods-noise
