# Noise Key

Toggle headphone noise cancellation on macOS with one shortcut. A sound confirms each change (Ping for on, Pop for off).

## Supported headphones

| Headphones | Toggle | Status |
| --- | --- | --- |
| AirPods with ANC | Noise Cancellation ↔ Off | Tested (AirPods 4) |
| Bose QC Ultra Headphones (2nd Gen) | ANC on ↔ off | Tested |
| Bose QC45, QuietComfort Headphones, QC Earbuds | Quiet ↔ Aware | Untested |
| Bose QC35 | ANC high ↔ off | Untested |
| Bose Noise Cancelling 700 | Most ↔ least cancelling | Untested |

Tested on macOS 26.2. Untested models follow [bosectl](https://github.com/aaronsb/bosectl)'s protocol notes. If you own one, please open an issue saying whether it works.

## Requirements

- macOS 26 or later
- Headphones selected as the sound output (name must include "AirPods" or "Bose")
- AirPods: Accessibility permission, Off listening mode enabled, Sound shown in the menu bar
- Bose: Bluetooth permission for the launcher or app

## Install

**Raycast Store:** install [Noise Key](https://www.raycast.com/nunuscloud/noise-key) from the Store. No scripts or folders to set up; grant the same permissions listed above.

For Tinycast, Raycast Script Commands, or the standalone app, download from [Releases](https://github.com/Nunuscloud/noise-key/releases). Builds are ad-hoc signed, not notarized. If you install both versions below, give them different shortcuts.

**Tinycast / Raycast Script Commands**

1. Extract `Raycast-AirPodsNoiseKey.zip` and run `bash install-raycast.sh`.
2. Add `~/Library/Application Support/NoiseKey/Raycast`:
   - Raycast: Settings → Extensions → Script Commands → Add Directories
   - Tinycast: Settings → Commands → Import Raycast Scripts
3. Assign a shortcut to **Toggle Headphone Noise Cancellation** (e.g. ⌃⌥N).
4. Allow Accessibility (AirPods) and Bluetooth (Bose) for the launcher.

**Standalone app**

1. Extract `AirPodsNoiseKey-macOS.zip` and move the app to Applications.
2. Launch it and allow Accessibility / Bluetooth.
3. Press ⌃⌥N or use the menu bar icon.

## Options

Set these as environment variables: for Raycast / Tinycast, add `export NAME=value` above the `exec` line of `toggle-airpods-noise.sh` in the folder above; for the app, run `launchctl setenv NAME value` and relaunch it.

| Variable | Effect |
| --- | --- |
| `NOISE_KEY_SILENT=1` | Mute sound feedback |
| `NOISE_KEY_NO_UPDATE_CHECK=1` | Disable the daily update check |
| `BOSE_MAC` | Pick a Bose device explicitly |

## Troubleshooting

- "Select your AirPods or Bose headphones…": the sound output is not a supported headset.
- "Bluetooth access is blocked…": allow the launcher in Privacy & Security → **Bluetooth** (separate from Accessibility).
- AirPods: the Sound menu may flash briefly, and a macOS UI change can break the toggle.

## Build

```sh
bash test.sh
bash build.sh && bash package.sh   # output in dist/
```

## License

MIT. Bose protocol details are ported from bosectl (MIT), see [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md). Sound menu selectors were referenced from [AirPodsToggle](https://github.com/chrbang/AirPodsToggle).
