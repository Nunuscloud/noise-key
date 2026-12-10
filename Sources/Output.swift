import CoreAudio
import Foundation

/// Name of the current default sound output, used to pick AirPods or Bose.
func defaultOutputName() -> String? {
    var address = AudioObjectPropertyAddress(mSelector: kAudioHardwarePropertyDefaultOutputDevice,
                                             mScope: kAudioObjectPropertyScopeGlobal,
                                             mElement: kAudioObjectPropertyElementMain)
    var device = AudioDeviceID(0)
    var size = UInt32(MemoryLayout<AudioDeviceID>.size)
    guard AudioObjectGetPropertyData(AudioObjectID(kAudioObjectSystemObject), &address, 0, nil, &size, &device) == noErr else { return nil }
    address.mSelector = kAudioObjectPropertyName
    var name: Unmanaged<CFString>?
    size = UInt32(MemoryLayout<Unmanaged<CFString>?>.size)
    guard AudioObjectGetPropertyData(device, &address, 0, nil, &size, &name) == noErr, let name else { return nil }
    return name.takeRetainedValue() as String
}

/// The default output is not a supported headset (e.g. built-in speakers).
/// This is a usage hint, not a failure: callers show guidance and exit cleanly.
struct UnsupportedOutput: Error, LocalizedError {
    let name: String
    var errorDescription: String? { outputGuidance(name, language: Locale.preferredLanguages.first ?? "en") }
}

func outputGuidance(_ name: String, language: String = "en") -> String {
    if language.hasPrefix("ko") {
        return "AirPods 또는 Bose 헤드폰을 사운드 출력으로 선택하세요. (현재: \(name))"
    }
    return "Select your AirPods or Bose headphones as the sound output. (Current: \(name))"
}

func toggleActiveNoise(
    outputName: () -> String? = defaultOutputName,
    bose: () throws -> String,
    airPods: () throws -> String = toggleNoise
) throws -> String {
    guard let name = outputName() else { throw NoiseError.message("Default audio output unavailable.") }
    if name.localizedCaseInsensitiveContains("Bose") { return try bose() }
    if name.localizedCaseInsensitiveContains("AirPods") { return try airPods() }
    throw UnsupportedOutput(name: name)
}
