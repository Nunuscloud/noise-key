# Noise Key

A small macOS utility for switching headphone noise cancellation using a keyboard shortcut.

> [!IMPORTANT]
> **Experimental v0.1.0.** The Swift binaries have been built successfully on macOS, but switching modes on physical AirPods has not yet been verified. Bose support is planned, not implemented.

## Features

- Toggle AirPods Noise Cancellation and Off.
- Standalone menu bar app (default hotkey: Control + Option + N).
- Raycast Script Command with a customizable hotkey.
- Universal Apple Silicon / Intel binaries.
- No third-party runtime dependencies, network requests, or telemetry.

## Requirements

- macOS 26 or later.
- Connected AirPods with noise control and the Off listening mode enabled.
- The AirPods device name must include "AirPods".
- Sound must be configured to always appear in the menu bar.
- Accessibility permission for the standalone app or the Raycast execution context.

## Build

Install Xcode Command Line Tools, then run:

```sh
bash build.sh
bash package.sh
```

The packages appear in `dist/`. Builds use ad-hoc signing, not Apple notarization.

## Usage

### Raycast

1. Extract the Raycast archive to a permanent location.
2. Open Raycast Settings → Script Commands → Add Script Directory.
3. Select the extracted folder.
4. Search for "Toggle AirPods Noise Cancellation" and assign a hotkey.
5. Grant Accessibility permission if requested.

### Standalone app

1. Extract and move AirPodsNoiseKey.app to Applications.
2. Launch it and grant Accessibility permission in System Settings → Privacy & Security.
3. Press Control + Option + N or use the headphones icon in the menu bar.

The app is not notarized. Review the source and build locally if preferred. Avoid assigning the same shortcut to both versions.

## Implementation and limitations

AirPods listening modes are controlled through the macOS Accessibility API and Sound menu. The menu may briefly appear when toggling. UI changes in macOS releases may break selectors. Current mode matching targets English, Korean and Japanese labels.

Bose QuietComfort Ultra 2 support is a future goal. The [bosectl](https://github.com/aaronsb/bosectl) project documents its BMAP protocol; no Bose backend is included yet.

## References

- [Raycast Script Commands](https://manual.raycast.com/script-commands)
- [AirPodsToggle](https://github.com/chrbang/AirPodsToggle) — reference for macOS Sound menu accessibility selectors.

## License

MIT.
