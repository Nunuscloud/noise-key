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
