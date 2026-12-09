import Foundation

/// Play a short, distinct macOS system sound after a successful toggle.
/// A sound playback failure must not turn a successful ANC change into an error.
func playNoiseFeedback(_ message: String) {
    guard ProcessInfo.processInfo.environment["NOISE_KEY_SILENT"] != "1" else { return }
    let sound: String
    if message.hasPrefix("Noise Cancellation ON") { sound = "Ping" }
    else if message.hasPrefix("Noise Cancellation OFF") { sound = "Pop" }
    else { return }
    // Let the headset audio path settle after the Bluetooth control request.
    Thread.sleep(forTimeInterval: 0.25)
    let player = Process()
    player.executableURL = URL(fileURLWithPath: "/usr/bin/afplay")
    player.arguments = ["-v", "0.35", "/System/Library/Sounds/\(sound).aiff"]
    player.standardOutput = FileHandle.nullDevice
    player.standardError = FileHandle.nullDevice
    do {
        try player.run()
        player.waitUntilExit()
    } catch {}
}

/// Tell the user to pick a headset as output: a soft sound plus a notification.
/// Best effort only; failures here never change the exit status.
func showOutputGuidance(_ message: String) {
    let silent = ProcessInfo.processInfo.environment["NOISE_KEY_SILENT"] == "1"
    let notify = startNotification(message)
    if !silent {
        let player = Process()
        player.executableURL = URL(fileURLWithPath: "/usr/bin/afplay")
        player.arguments = ["-v", "0.35", "/System/Library/Sounds/Funk.aiff"]
        player.standardOutput = FileHandle.nullDevice
        player.standardError = FileHandle.nullDevice
        do { try player.run(); player.waitUntilExit() } catch {}
    }
    if let notify, notify.isRunning { notify.waitUntilExit() }
}

/// Post a macOS notification titled "Noise Key"; returns the running osascript, if any.
@discardableResult
func startNotification(_ message: String) -> Process? {
    let notify = Process()
    notify.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
    // Pass the text as an argument so quotes in device names can't break the script.
    notify.arguments = ["-e", "on run argv", "-e", "display notification (item 1 of argv) with title \"Noise Key\"", "-e", "end run", message]
    notify.standardOutput = FileHandle.nullDevice
    notify.standardError = FileHandle.nullDevice
    do { try notify.run(); return notify } catch { return nil }
}

func postNotification(_ message: String) {
    startNotification(message)?.waitUntilExit()
}
