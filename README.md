# Noise Key

Toggle headphone noise cancellation on macOS with a keyboard shortcut.

- **AirPods**: Noise Cancellation ↔ Off
- **Bose**: ANC on/off (QC Ultra 2nd Gen built in; other models via [bosectl](https://github.com/aaronsb/bosectl))
- Ping on ON, Pop on OFF
- Universal Apple Silicon / Intel binaries, no network access

> Experimental. Verified with AirPods 4 (ANC) and Bose QC Ultra Headphones (2nd Gen) on macOS 26.2.

## Requirements

- macOS 26 or later
- Headphones selected as the sound output (name must include "AirPods" or "Bose")
- AirPods: Accessibility permission, Off listening mode enabled, Sound shown in the menu bar
- Bose: Bluetooth permission

## Install

Download from [Releases](https://github.com/nunucloud/noise-key/releases).

### Raycast / Tinycast

1. Extract `Raycast-AirPodsNoiseKey.zip` and run `bash install-raycast.sh`. The script is installed to `~/Library/Application Support/NoiseKey/Raycast`.
2. Register that folder:
   - **Raycast**: Settings → Extensions → Script Commands → Add Directories
   - **Tinycast**: Settings → Commands → Import Raycast Scripts
3. Assign a shortcut to **Toggle Headphone Noise Cancellation** (e.g. ⌃⌥N).
4. Allow Accessibility (AirPods) and Bluetooth (Bose) for the launcher.

### Standalone app

1. Extract `AirPodsNoiseKey-macOS.zip` and move the app to Applications.
2. Launch it and allow Accessibility / Bluetooth.
3. Press ⌃⌥N or use the menu bar icon.

Don't assign the same shortcut to both versions. Builds are ad-hoc signed, not notarized.

## Options

| Variable | Effect |
| --- | --- |
| `NOISE_KEY_SILENT=1` | Mute sound feedback |
| `BOSE_MAC` | Pick a Bose device explicitly |
| `BMAP_DEVICE` | Model for the bosectl fallback |

## Notes

- AirPods are controlled through the Sound menu via Accessibility. The menu may flash briefly, and macOS UI changes can break it.
- Bose is controlled directly over Bluetooth (BMAP). For models the built-in path can't read, an installed bosectl is used.

## Build

```sh
bash test.sh
bash build.sh && bash package.sh   # output in dist/
```

## License

MIT. Bose protocol details are ported from bosectl (MIT), see [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md). Sound menu selectors were referenced from [AirPodsToggle](https://github.com/chrbang/AirPodsToggle).
