# Noise Key

A small macOS utility for switching headphone noise cancellation using a keyboard shortcut.

> [!IMPORTANT]
> **Experimental v0.2.3.** AirPods 4 (ANC) mode switching in both directions has been verified via Raycast on macOS 26.2. Bose ANC on/off has been verified via the Noise Key CLI on QuietComfort Ultra Headphones (2nd Gen). Other models and standalone hotkeys have not yet been verified on physical hardware.

## Features

- Toggle AirPods Noise Cancellation and Off, or Bose ANC on/off using bosectl.
- Standalone menu bar app (default hotkey: Control + Option + N).
- Raycast Script Command with a customizable hotkey.
- Distinct audible confirmation: Ping for ANC ON, Pop for ANC OFF (successful commands only).
- Universal Apple Silicon / Intel binaries.
- AirPods needs no third-party runtime dependencies. Bose requires bosectl. Noise Key itself sends no network requests or telemetry.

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

Both ZIPs contain prebuilt universal Apple Silicon / Intel binaries. No Xcode or local compilation is required. Bose still requires bosectl; downloads are ad-hoc signed, not notarized.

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
8. Close Settings and press the shortcut with your headphones connected. For AirPods, grant Accessibility permission when needed; for Bose, install bosectl as described below.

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
 
Install [bosectl](https://github.com/aaronsb/bosectl) using its upstream instructions, for example:
 
```sh
git clone https://github.com/aaronsb/bosectl.git
pipx install ./bosectl/python
bosectl anc
```
 
The device must support the upstream ANC toggle and return `on` or `off`. Select a Bose-named device as the default audio output. Noise Key searches ~/.local/bin, /opt/homebrew/bin and /usr/local/bin for bosectl. Pair only one supported Bose device when using automatic discovery, or configure BOSE_MAC and BMAP_DEVICE in the launching environment as documented upstream. Bluetooth permission may be required. The toggle reads the ANC setting, writes its opposite and reads it back over a single Bluetooth session, using the pybmap library that ships with bosectl (falling back to two bosectl CLI calls if that library can't be loaded). This does not switch to Aware mode. Unsupported devices or failed verification produce an error. Verified on Bose QuietComfort Ultra Headphones (2nd Gen), macOS 26.2, on December 9, 2026: default device detection, OFF → ON and ON → OFF, including state readback. A brief audio interruption was reported when changing ANC via bosectl; playback resumed automatically. Other Bose models are unverified.
 
Run `bash test.sh` for mock-based Bose toggle tests.

## References

- [Raycast Script Commands](https://manual.raycast.com/script-commands)
- [AirPodsToggle](https://github.com/chrbang/AirPodsToggle) — reference for macOS Sound menu accessibility selectors.

## License

MIT.
