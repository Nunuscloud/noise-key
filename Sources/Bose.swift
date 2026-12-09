import Foundation
import CoreAudio

func defaultOutputName() -> String? {
    var address = AudioObjectPropertyAddress(mSelector: kAudioHardwarePropertyDefaultOutputDevice, mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
    var device: AudioDeviceID = 0
    var size = UInt32(MemoryLayout<AudioDeviceID>.size)
    guard AudioObjectGetPropertyData(AudioObjectID(kAudioObjectSystemObject), &address, 0, nil, &size, &device) == noErr else { return nil }
    address.mSelector = kAudioObjectPropertyName
    var name: CFString = "" as CFString
    size = UInt32(MemoryLayout<CFString>.size)
    guard AudioObjectGetPropertyData(device, &address, 0, nil, &size, &name) == noErr else { return nil }
    return name as String
}

func boseCommand(_ args: [String]) throws -> String {
    let fm = FileManager.default
    let home = fm.homeDirectoryForCurrentUser.path
    let candidates = [home + "/.local/bin/bosectl", "/opt/homebrew/bin/bosectl", "/usr/local/bin/bosectl"]
    guard let path = candidates.first(where: { fm.isExecutableFile(atPath: $0) }) else {
        throw NoiseError.message("Bose support requires bosectl. See the README for installation.")
    }
    let process = Process()
    let pipe = Pipe()
    process.executableURL = URL(fileURLWithPath: path)
    process.arguments = args
    process.standardOutput = pipe
    process.standardError = pipe
    try process.run()
    let timer = DispatchSource.makeTimerSource(queue: .global())
    timer.schedule(deadline: .now() + 20)
    timer.setEventHandler { if process.isRunning { process.terminate() } }
    timer.resume()
    let data = pipe.fileHandleForReading.readDataToEndOfFile()
    process.waitUntilExit()
    timer.cancel()
    let output = String(decoding: data, as: UTF8.self).trimmingCharacters(in: .whitespacesAndNewlines)
    guard process.terminationStatus == 0 else { throw NoiseError.message("bosectl failed: " + output) }
    return output
}

func toggleBose(run: ([String]) throws -> String = boseCommand) throws -> String {
    let current = try run(["anc"]).lowercased()
    guard current == "on" || current == "off" else {
        throw NoiseError.message("Bose ANC state unavailable or unsupported: " + current)
    }
    let target = current == "on" ? "off" : "on"
    _ = try run(["anc", target])
    guard try run(["anc"]).lowercased() == target else {
        throw NoiseError.message("Bose ANC change could not be verified.")
    }
    return "Noise Cancellation " + target.uppercased() + " (Bose)"
}

/// The default output is not a supported headset (e.g. built-in speakers).
/// This is a usage hint, not a failure: callers show guidance and exit cleanly.
struct UnsupportedOutput: Error, LocalizedError {
    let name: String
    var errorDescription: String? { outputGuidance(name) }
}

func outputGuidance(_ name: String, language: String = Locale.preferredLanguages.first ?? "en") -> String {
    if language.hasPrefix("ko") {
        return "AirPods 또는 Bose 헤드폰을 사운드 출력으로 선택하세요. (현재: \(name))"
    }
    return "Select your AirPods or Bose headphones as the sound output. (Current: \(name))"
}

func toggleActiveNoise(
    outputName: () -> String? = defaultOutputName,
    bose: () throws -> String = { try toggleBose() },
    airPods: () throws -> String = toggleNoise
) throws -> String {
    guard let name = outputName() else { throw NoiseError.message("Default audio output unavailable.") }
    if name.localizedCaseInsensitiveContains("Bose") { return try bose() }
    if name.localizedCaseInsensitiveContains("AirPods") { return try airPods() }
    throw UnsupportedOutput(name: name)
}
