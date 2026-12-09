# Noise Key

A small macOS utility for switching headphone noise cancellation using a keyboard shortcut.

> [!IMPORTANT]
> **Experimental v0.2.3.** AirPods 4 (ANC) mode switching in both directions has been verified via Raycast on macOS 26.2. Bose ANC on/off has been verified via the Noise Key CLI on QuietComfort Ultra Headphones (2nd Gen). Other models and standalone hotkeys have not yet been verified on physical hardware.

## Features

- Toggle AirPods Noise Cancellation and Off, or Bose ANC on/off (built-in for QC Ultra 2nd Gen; other models via bosectl).
- Standalone menu bar app (default hotkey: Control + Option + N).
- Raycast Script Command with a customizable hotkey.
- Distinct audible confirmation: Ping for ANC ON, Pop for ANC OFF (successful commands only).
- Universal Apple Silicon / Intel binaries.
- AirPods and Bose QC Ultra (2nd Gen) need no third-party runtime dependencies. Other Bose models require bosectl. Noise Key itself sends no network requests or telemetry.

## Requirements

- macOS 26 or later.
- Select the headphones as the default audio output. For AirPods, enable the Off listening mode.
- The AirPods device name must include "AirPods".
- Sound must be configured to always appear in the menu bar.
- Accessibility permission for the AirPods backend (standalone app or Raycast execution context).

## Download (no build required)

Open [GitHub Releases](https://github.com/nunucloud/noise-key/releases) and select the newest published version.

| Asset | Use |
| --- | --- |
| `Raycast-AirPodsNoiseKey.zip` | Raycast users |
| `AirPodsNoiseKey-macOS.zip` | Standalone menu bar app |
| `SHA256SUMS` | Optional integrity verification |

Both ZIPs contain prebuilt universal Apple Silicon / Intel binaries. No Xcode or local compilation is required. Bose models other than QC Ultra (2nd Gen) still require bosectl; downloads are ad-hoc signed, not notarized.

To verify downloads, place the ZIPs and checksum file together and run `shasum -a 256 -c SHA256SUMS`.

## Build (developers only)

Install Xcode Command Line Tools, then run:

```sh
bash build.sh
bash package.sh
```

The packages appear in `dist/`. Builds use ad-hoc signing, not Apple notarization.

### Release automation

On main, bump `CFBundleShortVersionString` and `CFBundleVersion` in `Info.plist`. GitHub Actions tests, builds universal binaries, checks signatures and ZIP integrity, generates SHA-256 checksums and creates the corresponding versioned prerelease with all three assets. It also supports manual dispatch; an existing complete release is not overwritten.

## Usage

### Raycast

Download and extract `Raycast-AirPodsNoiseKey.zip` from [Releases](https://github.com/nunucloud/noise-key/releases), or build from source. From the extracted folder (or source checkout), optionally install the script to a stable location:

```sh
bash install-raycast.sh
```

The helper copies the command and binary to `~/Library/Application Support/NoiseKey/Raycast`. It does not modify Raycast's private settings. Alternatively, register the extracted folder directly (keep it in place).

**Register in Raycast**

1. Open Raycast and press **⌘ ,** to open Settings.
2. Select **Extensions** → **Script Commands** in the list.
3. On the right, click **Add Directories**.
4. In the folder picker press **⌘ ⇧ G**, paste the script directory printed by the installer, press Return, then click **Open**.
5. Search Extensions for **Toggle Headphone Noise Cancellation**.
6. Select the script and click **Record Hotkey** in its Hotkey column.
7. Press **⌃ ⌥ N** (or your preferred combination). Raycast displays “Your new hotkey is set!”.
8. Close Settings and press the shortcut with your headphones connected. For AirPods, grant Accessibility permission when needed; for Bose, grant Bluetooth permission when asked.

The Raycast registration and hotkey assignment were verified on macOS 26.2. Actual toggling from the Raycast hotkey remains unverified; the Bose CLI was tested in both directions.

### Standalone app

1. Download `AirPodsNoiseKey-macOS.zip` from Releases, extract it, and move AirPodsNoiseKey.app to Applications.
2. Launch it and grant Accessibility permission in System Settings → Privacy & Security → Accessibility. Enable AirPodsNoiseKey, or add the app from Applications using the + button. If the permission alert persists, quit and relaunch the app. For Raycast, enable Raycast instead.
3. Press Control + Option + N or use the headphones icon in the menu bar.

The app is not notarized. Review the source and build locally if preferred. Avoid assigning the same shortcut to both versions.

## Sound feedback

On successful ANC changes, Noise Key plays a short macOS system sound (Ping for ON, Pop for OFF) at reduced volume. Set `NOISE_KEY_SILENT=1` in the launching environment to mute feedback. Playback errors do not affect the ANC result.

## Implementation and limitations

AirPods listening modes are controlled through the macOS Accessibility API and Sound menu. The menu may briefly appear when toggling. UI changes in macOS releases may break selectors. Current mode matching targets English, Korean and Japanese labels.

### Bose (experimental)

Noise Key talks to Bose headphones directly over Bluetooth (BMAP over RFCOMM via IOBluetooth); nothing needs to be installed. Select a Bose-named device as the default audio output and grant Bluetooth permission (to the app, or to the launcher running the script) when asked. The toggle reads the ANC setting, writes its opposite and reads it back in one Bluetooth session. This does not switch to Aware mode. Failed verification produces an error. Set BOSE_MAC in the launching environment to pick a device explicitly.

The built-in path targets QuietComfort Ultra Headphones (2nd Gen) and models exposing the same ANC setting. For other models, install [bosectl](https://github.com/aaronsb/bosectl) (for example `pipx install ./bosectl/python` from a clone); Noise Key uses it automatically, from ~/.local/bin, /opt/homebrew/bin or /usr/local/bin, when the built-in path can't reach the setting and nothing has been written to the headphones. BMAP_DEVICE selects the upstream model.

bosectl's earlier CLI path was verified on QuietComfort Ultra Headphones (2nd Gen), macOS 26.2, on December 9, 2026 (OFF → ON and ON → OFF with readback). A brief audio interruption may occur when changing ANC. The built-in path and other Bose models are unverified on hardware. The BMAP protocol details are ported from bosectl (MIT); see THIRD_PARTY_NOTICES.md.
 
Run `bash test.sh` for mock-based Bose toggle tests.

## References

- [Raycast Script Commands](https://manual.raycast.com/script-commands)
- [AirPodsToggle](https://github.com/chrbang/AirPodsToggle) — reference for macOS Sound menu accessibility selectors.

## License

MIT.
