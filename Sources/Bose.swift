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

func bosectlPath() throws -> String {
    let fm = FileManager.default
    let home = fm.homeDirectoryForCurrentUser.path
    let candidates = [home + "/.local/bin/bosectl", "/opt/homebrew/bin/bosectl", "/usr/local/bin/bosectl"]
    guard let path = candidates.first(where: { fm.isExecutableFile(atPath: $0) }) else {
        throw NoiseError.message("Bose support requires bosectl. See the README for installation.")
    }
    return path
}

/// Run a process with a hard timeout; returns exit status and combined output.
func runProcess(_ executable: String, _ args: [String], timeout: TimeInterval = 20) throws -> (Int32, String) {
    let process = Process()
    let pipe = Pipe()
    process.executableURL = URL(fileURLWithPath: executable)
    process.arguments = args
    process.standardOutput = pipe
    process.standardError = pipe
    try process.run()
    let timer = DispatchSource.makeTimerSource(queue: .global())
    timer.schedule(deadline: .now() + timeout)
    timer.setEventHandler { if process.isRunning { process.terminate() } }
    timer.resume()
    let data = pipe.fileHandleForReading.readDataToEndOfFile()
    process.waitUntilExit()
    timer.cancel()
    return (process.terminationStatus, String(decoding: data, as: UTF8.self).trimmingCharacters(in: .whitespacesAndNewlines))
}

func boseCommand(_ args: [String]) throws -> String {
    let (status, output) = try runProcess(try bosectlPath(), args)
    guard status == 0 else { throw NoiseError.message("bosectl failed: " + output) }
    return output
}

/// Fallback path through the bosectl CLI: two Bluetooth sessions.
/// `bosectl anc <state>` re-reads the setting after writing, so its output is the verification.
func toggleBose(run: ([String]) throws -> String = boseCommand) throws -> String {
    let current = try run(["anc"]).lowercased()
    guard current == "on" || current == "off" else {
        throw NoiseError.message("Bose ANC state unavailable or unsupported: " + current)
    }
    let target = current == "on" ? "off" : "on"
    guard try run(["anc", target]).lowercased() == target else {
        throw NoiseError.message("Bose ANC change could not be verified.")
    }
    return "Noise Cancellation " + target.uppercased() + " (Bose)"
}

/// Read, write and verify ANC over ONE Bluetooth session using bosectl's own pybmap.
/// Each bosectl run reconnects (SDP query, RFCOMM open, settle delay), so this
/// is the main latency win. Exit 3 means "helper unavailable" and nothing was sent.
let boseToggleScript = """
import os, sys
try:
    import pybmap
except ImportError:
    sys.path.insert(0, os.path.join(os.path.dirname(os.path.realpath(sys.argv[1])), "python"))
    try:
        import pybmap
    except Exception as e:
        print("pybmap unavailable: %s" % e); sys.exit(3)
mac = os.environ.get("BOSE_MAC") or os.environ.get("BMAP_MAC") or None
device_type = os.environ.get("BMAP_DEVICE") or None
try:
    dev = pybmap.connect(mac=mac, device_type=device_type)
except Exception as e:
    print("Connection failed: %s" % e); sys.exit(1)
try:
    if not dev.has_feature("audio_settings") and not getattr(dev._device, "SUPPORTS_ANC_TOGGLE", True):
        print("unsupported"); sys.exit(4)
    current = bool(dev.audio_settings().anc_toggle)
    dev.set_anc(not current)
    if bool(dev.audio_settings().anc_toggle) == current:
        print("verify failed"); sys.exit(5)
    print("off" if current else "on")
except Exception as e:
    print("%s: %s" % (type(e).__name__, e)); sys.exit(1)
finally:
    dev.close()
"""

/// Interpreter from bosectl's shebang, e.g. a pipx venv python or `/usr/bin/env python3`.
func boseInterpreter(shebang line: String) -> [String]? {
    guard line.hasPrefix("#!") else { return nil }
    let parts = line.dropFirst(2).split(separator: " ").map(String.init)
    guard let first = parts.first, parts.contains(where: { $0.contains("python") }) else { return nil }
    return [first] + parts.dropFirst()
}

func toggleBoseFast() throws -> String? {
    let path = try bosectlPath()
    let real = (try? FileManager.default.destinationOfSymbolicLink(atPath: path))
        .map { URL(fileURLWithPath: $0, relativeTo: URL(fileURLWithPath: path).deletingLastPathComponent()).path } ?? path
    guard let handle = FileHandle(forReadingAtPath: real) else { return nil }
    let head = String(decoding: handle.readData(ofLength: 256), as: UTF8.self)
    try? handle.close()
    guard let interpreter = boseInterpreter(shebang: head.components(separatedBy: "\n").first ?? "") else { return nil }
    let (status, output) = try runProcess(interpreter[0], Array(interpreter.dropFirst()) + ["-c", boseToggleScript, path])
    switch status {
    case 0:
        let state = output.split(separator: "\n").last.map(String.init)?.lowercased() ?? ""
        guard state == "on" || state == "off" else { throw NoiseError.message("Bose ANC change could not be verified.") }
        return "Noise Cancellation " + state.uppercased() + " (Bose)"
    case 3: return nil
    case 4: throw NoiseError.message("Bose ANC state unavailable or unsupported: unsupported")
    case 5: throw NoiseError.message("Bose ANC change could not be verified.")
    default: throw NoiseError.message("bosectl failed: " + output)
    }
}

/// Native IOBluetooth first (no install needed). Only when nothing was written to the
/// headset, fall back to an installed bosectl for models the native path doesn't cover.
func toggleBoseAuto() throws -> String {
    do { return try toggleBoseNative() }
    catch NativeBoseError.failed(let reason) { throw NoiseError.message(reason) }
    catch NativeBoseError.unavailable(let reason) {
        // bosectl would hit the same permission wall; report the real cause instead.
        guard reason != bluetoothBlockedMessage, (try? bosectlPath()) != nil else { throw NoiseError.message(reason) }
        if let result = try toggleBoseFast() { return result }
        return try toggleBose()
    }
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
    bose: () throws -> String = toggleBoseAuto,
    airPods: () throws -> String = toggleNoise
) throws -> String {
    guard let name = outputName() else { throw NoiseError.message("Default audio output unavailable.") }
    if name.localizedCaseInsensitiveContains("Bose") { return try bose() }
    if name.localizedCaseInsensitiveContains("AirPods") { return try airPods() }
    throw UnsupportedOutput(name: name)
}
