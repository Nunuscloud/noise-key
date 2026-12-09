# Noise Key

A small macOS utility for switching headphone noise cancellation using a keyboard shortcut.

> [!IMPORTANT]
> **Experimental v0.2.0.** The Swift binaries have been built successfully on macOS, but switching modes on physical AirPods has not yet been verified. Bose ANC on/off has been verified via the Noise Key CLI on QuietComfort Ultra Headphones (2nd Gen). Raycast and standalone hotkeys have not yet been verified on physical hardware.

## Features

- Toggle AirPods Noise Cancellation and Off, or Bose ANC on/off using bosectl.
- Standalone menu bar app (default hotkey: Control + Option + N).
- Raycast Script Command with a customizable hotkey.
- Universal Apple Silicon / Intel binaries.
- AirPods needs no third-party runtime dependencies. Bose requires bosectl. Noise Key itself sends no network requests or telemetry.

## Requirements

- macOS 26 or later.
- Select the headphones as the default audio output. For AirPods, enable the Off listening mode.
- The AirPods device name must include "AirPods".
- Sound must be configured to always appear in the menu bar.
- Accessibility permission for the AirPods backend (standalone app or Raycast execution context).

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
4. Search for "Toggle Headphone Noise Cancellation" and assign a hotkey.
5. Grant Accessibility permission if requested.

### Standalone app

1. Extract and move AirPodsNoiseKey.app to Applications.
2. Launch it and grant Accessibility permission in System Settings → Privacy & Security.
3. Press Control + Option + N or use the headphones icon in the menu bar.

The app is not notarized. Review the source and build locally if preferred. Avoid assigning the same shortcut to both versions.

## Implementation and limitations

AirPods listening modes are controlled through the macOS Accessibility API and Sound menu. The menu may briefly appear when toggling. UI changes in macOS releases may break selectors. Current mode matching targets English, Korean and Japanese labels.

### Bose (experimental)
 
Install [bosectl](https://github.com/aaronsb/bosectl) using its upstream instructions, for example:
 
```sh
git clone https://github.com/aaronsb/bosectl.git
pipx install ./bosectl/python
bosectl anc
```
 
The device must support the upstream ANC toggle and return `on` or `off`. Select a Bose-named device as the default audio output. Noise Key searches ~/.local/bin, /opt/homebrew/bin and /usr/local/bin for bosectl. Pair only one supported Bose device when using automatic discovery, or configure BOSE_MAC and BMAP_DEVICE in the launching environment as documented upstream. Bluetooth permission may be required. The toggle reads the ANC setting, writes its opposite and reads back the setting. This does not switch to Aware mode. Unsupported devices or failed verification produce an error. Verified on Bose QuietComfort Ultra Headphones (2nd Gen), macOS 26.2, on December 9, 2026: default device detection, OFF → ON and ON → OFF, including state readback. A brief audio interruption was reported when changing ANC via bosectl; playback resumed automatically. Other Bose models are unverified.
 
Run `bash test.sh` for mock-based Bose toggle tests.

## References

- [Raycast Script Commands](https://manual.raycast.com/script-commands)
- [AirPodsToggle](https://github.com/chrbang/AirPodsToggle) — reference for macOS Sound menu accessibility selectors.

## License

MIT.
