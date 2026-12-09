#!/bin/bash
# Prepare a stable script directory. Raycast registration is done in its UI.
set -euo pipefail
cd "$(dirname "$0")"
source_dir="$PWD"
if [[ -x "$source_dir/dist/Raycast-AirPodsNoiseKey/bin/airpods-noise" ]]; then
  source_dir="$source_dir/dist/Raycast-AirPodsNoiseKey"
fi
if [[ ! -x "$source_dir/bin/airpods-noise" ]]; then
  echo "Extract the Raycast release archive or run bash build.sh && bash package.sh first." >&2
  exit 1
fi
target="$HOME/Library/Application Support/NoiseKey/Raycast"
mkdir -p "$target/bin"
install -m 755 "$source_dir/toggle-airpods-noise.sh" "$target/toggle-airpods-noise.sh"
install -m 644 "$source_dir/noise-key.png" "$target/noise-key.png"
install -m 755 "$source_dir/bin/airpods-noise" "$target/bin/airpods-noise"
printf '\nRaycast script directory:\n%s\n\n' "$target"
printf '%s\n' 'Raycast Settings → Extensions → Script Commands → Add Directories' 'Select the directory above, search for Toggle Headphone Noise Cancellation, then Record Hotkey.'
