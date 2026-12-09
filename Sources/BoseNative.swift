import Foundation
import IOBluetooth

// Native Bose ANC toggle over BMAP (Bose Messaging And Protocol) via IOBluetooth RFCOMM.
// Protocol details ported from bosectl (MIT, Copyright (c) 2026 Aaron Bockelie):
// https://github.com/aaronsb/bosectl — see THIRD_PARTY_NOTICES.md.
//
// QC Ultra (2nd Gen) and siblings expose AudioModesSettingsConfig at function
// block 31, function 10 on RFCOMM channel 2. Its 5-byte payload is
// [cnc_level, auto_cnc, spatial, wind_block, anc_toggle].

let bmapAudioSettings: (fblock: UInt8, function: UInt8) = (31, 10)
let bmapRFCOMMChannel: BluetoothRFCOMMChannelID = 2
let bmapOpGet: UInt8 = 1, bmapOpSetGet: UInt8 = 2, bmapOpError: UInt8 = 4

struct BmapFrame: Equatable {
    let fblock: UInt8, function: UInt8, op: UInt8
    let payload: [UInt8]
}

func bmapPacket(_ fblock: UInt8, _ function: UInt8, _ op: UInt8, _ payload: [UInt8] = []) -> [UInt8] {
    [fblock, function, op & 0x0F, UInt8(payload.count)] + payload
}

/// Split a byte stream into complete frames; a trailing partial frame is ignored.
func bmapFrames(_ data: [UInt8]) -> [BmapFrame] {
    var frames = [BmapFrame]()
    var i = 0
    while i + 4 <= data.count {
        let length = Int(data[i + 3])
        guard i + 4 + length <= data.count else { break }
        frames.append(BmapFrame(fblock: data[i], function: data[i + 1], op: data[i + 2] & 0x0F,
                                payload: Array(data[i + 4 ..< i + 4 + length])))
        i += 4 + length
    }
    return frames
}

/// The device's answer for an address, skipping unrelated notifications.
func bmapReply(_ data: [UInt8], _ fblock: UInt8, _ function: UInt8) -> BmapFrame? {
    bmapFrames(data).last { $0.fblock == fblock && $0.function == function }
}

/// `unavailable`: nothing was written to the headset, so another backend may be tried.
/// `failed`: a write may have reached the headset; never retry elsewhere (it could double-toggle).
enum NativeBoseError: Error {
    case unavailable(String)
    case failed(String)
}

final class BmapSession: NSObject, IOBluetoothRFCOMMChannelDelegate {
    private var channel: IOBluetoothRFCOMMChannel?
    private var buffer = [UInt8]()
    private var openCompleted = false
    private var openStatus: IOReturn = kIOReturnSuccess
    private var closed = false

    func open(_ device: IOBluetoothDevice) -> Bool {
        openCompleted = false
        closed = false
        var rawChannel: IOBluetoothRFCOMMChannel?
        guard device.openRFCOMMChannelSync(&rawChannel, withChannelID: bmapRFCOMMChannel, delegate: self) == kIOReturnSuccess,
              let opened = rawChannel else { return false }
        channel = opened
        pump(timeout: 3) { self.openCompleted || opened.isOpen() }
        return opened.isOpen() && openStatus == kIOReturnSuccess
    }

    func request(_ packet: [UInt8], _ fblock: UInt8, _ function: UInt8, timeout: TimeInterval = 3) -> BmapFrame?? {
        guard let channel else { return nil }
        buffer.removeAll()
        var bytes = packet
        let status = bytes.withUnsafeMutableBytes { channel.writeSync($0.baseAddress, length: UInt16($0.count)) }
        guard status == kIOReturnSuccess else { return nil }      // not written
        var reply: BmapFrame?
        pump(timeout: timeout) {
            reply = bmapReply(self.buffer, fblock, function)
            return reply != nil || self.closed
        }
        return .some(reply)                                         // written; reply may be nil
    }

    func close() {
        _ = channel?.close()
        channel = nil
    }

    func pump(timeout: TimeInterval, until done: () -> Bool = { false }) {
        let deadline = Date().addingTimeInterval(timeout)
        while !done() && Date() < deadline {
            RunLoop.current.run(mode: .default, before: Date(timeIntervalSinceNow: 0.01))
        }
    }

    func rfcommChannelData(_ rfcommChannel: IOBluetoothRFCOMMChannel!, data dataPointer: UnsafeMutableRawPointer!, length dataLength: Int) {
        guard let dataPointer else { return }
        buffer += Array(UnsafeRawBufferPointer(start: dataPointer, count: dataLength))
    }

    func rfcommChannelOpenComplete(_ rfcommChannel: IOBluetoothRFCOMMChannel!, status error: IOReturn) {
        openCompleted = true
        openStatus = error
    }

    func rfcommChannelClosed(_ rfcommChannel: IOBluetoothRFCOMMChannel!) {
        closed = true
    }
}

func pairedBluetoothDevices() -> [IOBluetoothDevice] {
    IOBluetoothDevice.pairedDevices() as? [IOBluetoothDevice] ?? []
}

/// Without Bluetooth permission macOS still lists paired devices but reports every one
/// (even an in-use trackpad) as disconnected, and refuses RFCOMM.
func bluetoothAccessLooksBlocked(_ paired: [IOBluetoothDevice]) -> Bool {
    !paired.isEmpty && !paired.contains { $0.isConnected() }
}

let bluetoothBlockedMessage = "Bluetooth access is blocked for the app running Noise Key. Allow it in System Settings → Privacy & Security → Bluetooth, then relaunch that app."

/// Pick the headset by name rather than connection state, which permission can hide.
func boseDevice(outputName: String?, paired: [IOBluetoothDevice]) -> IOBluetoothDevice? {
    let env = ProcessInfo.processInfo.environment
    if let mac = env["BOSE_MAC"] ?? env["BMAP_MAC"], !mac.isEmpty, let device = IOBluetoothDevice(addressString: mac) {
        return device
    }
    let bose = paired.filter { ($0.name ?? "").localizedCaseInsensitiveContains("Bose") }
    if let outputName, let match = paired.first(where: { $0.name == outputName }) { return match }
    return bose.first { $0.isConnected() } ?? bose.first
}

func toggleBoseNative(outputName: String? = defaultOutputName()) throws -> String {
    let env = ProcessInfo.processInfo.environment
    if let model = env["BMAP_DEVICE"], !model.isEmpty, !["qc_ultra2", "qc_ultra2_earbuds", "ultra_open"].contains(model) {
        throw NativeBoseError.unavailable("model \(model) is not handled natively")
    }
    let paired = pairedBluetoothDevices()
    let blocked = bluetoothAccessLooksBlocked(paired)
    guard let device = boseDevice(outputName: outputName, paired: paired) else {
        throw NativeBoseError.unavailable(blocked ? bluetoothBlockedMessage : "No paired Bose headphones found.")
    }
    if !device.isConnected() && !blocked { _ = device.openConnection() }
    let session = BmapSession()
    if !session.open(device) {
        session.close()
        if blocked { throw NativeBoseError.unavailable(bluetoothBlockedMessage) }
        // macOS may not have registered the headset's services yet: query SDP once and retry.
        _ = device.performSDPQuery(nil)
        session.pump(timeout: 1.5)
        guard session.open(device) else {
            session.close()
            throw NativeBoseError.unavailable("Could not open the Bose control channel.")
        }
    }
    defer { session.close() }

    let (fb, fn) = bmapAudioSettings
    guard case let .some(current?) = session.request(bmapPacket(fb, fn, bmapOpGet), fb, fn),
          current.op != bmapOpError, current.payload.count >= 5 else {
        throw NativeBoseError.unavailable("ANC setting is not readable on this model.")
    }
    var payload = Array(current.payload.prefix(5))
    let target = payload[4] == 0
    payload[4] = target ? 1 : 0

    switch session.request(bmapPacket(fb, fn, bmapOpSetGet, payload), fb, fn) {
    case .none:
        throw NativeBoseError.unavailable("Could not send the ANC change.")
    case .some(.none):
        throw NativeBoseError.failed("No response from the headphones after the ANC change.")
    case .some(.some(let ack)) where ack.op == bmapOpError:
        throw NativeBoseError.failed("The headphones rejected the ANC change.")
    default: break
    }
    guard case let .some(after?) = session.request(bmapPacket(fb, fn, bmapOpGet), fb, fn),
          after.payload.count >= 5, (after.payload[4] != 0) == target else {
        throw NativeBoseError.failed("Bose ANC change could not be verified.")
    }
    return "Noise Cancellation " + (target ? "ON" : "OFF") + " (Bose)"
}
