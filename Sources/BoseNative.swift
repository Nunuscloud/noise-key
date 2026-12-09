import Foundation
import IOBluetooth

// Native Bose ANC toggle over BMAP (Bose Messaging And Protocol) via IOBluetooth RFCOMM.
// Protocol details ported from bosectl (MIT, Copyright (c) 2026 Aaron Bockelie):
// https://github.com/aaronsb/bosectl — see THIRD_PARTY_NOTICES.md.
//
// Models differ in channel and in what "noise cancelling" is, so the control is found by
// reading, never guessed from the name (per-model notes in bosectl's pybmap/devices):
//   [31,10] AudioSettings anc_toggle  QC Ultra (2nd Gen) family, channel 2
//   [31,3]  mode Quiet <-> Aware       QC45, QuietComfort Headphones, QC Earbuds, channel 8
//   [1,6]   ANR high <-> off           QC35 (needs a GET [0,1] first), channel 8
//   [1,5]   CNC step 0 <-> max         Noise Cancelling 700 (needs notifications [9,2]), channel 8

let bmapChannels: [BluetoothRFCOMMChannelID] = [2, 8, 9]
let bmapOpGet: UInt8 = 1, bmapOpSetGet: UInt8 = 2, bmapOpError: UInt8 = 4, bmapOpStart: UInt8 = 5
let bmapNC700Notifications: [UInt8] = [0x01, 0x00, 0x05, 0x02, 0x37]

enum BoseAncControl: Equatable {
    case audioSettings([UInt8])          // [cnc_level, auto_cnc, spatial, wind_block, anc_toggle]
    case mode(UInt8)                     // 0 = Quiet, 1 = Aware, 2+ = custom
    case anr(UInt8)                      // 0 = off, 1 = high, 2 = wind, 3 = low
    case cnc(level: UInt8, max: UInt8)   // 0 = most cancelling

    var isOn: Bool {
        switch self {
        case .audioSettings(let p): return p[4] != 0
        case .mode(let index): return index != 1
        case .anr(let level): return level != 0
        case .cnc(let level, let max): return level < max
        }
    }

    /// The same control flipped to the other state.
    var toggled: BoseAncControl {
        switch self {
        case .audioSettings(var p): p[4] = p[4] == 0 ? 1 : 0; return .audioSettings(p)
        case .mode: return .mode(isOn ? 1 : 0)
        case .anr: return .anr(isOn ? 0 : 1)
        case .cnc(_, let max): return .cnc(level: isOn ? max : 0, max: max)
        }
    }
}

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

/// The request/reply side of a BMAP connection; tests replay recorded exchanges through it.
protocol BmapLink: AnyObject {
    /// nil: not written. .some(nil): written, no reply in time.
    func request(_ packet: [UInt8], _ fblock: UInt8, _ function: UInt8, timeout: TimeInterval) -> BmapFrame??
    func pump(timeout: TimeInterval, until done: () -> Bool)
}

extension BmapLink {
    /// A read; nil when unsupported, unanswered or not sent.
    func get(_ fblock: UInt8, _ function: UInt8, timeout: TimeInterval = 1.5) -> BmapFrame? {
        guard case let .some(frame?) = request(bmapPacket(fblock, function, bmapOpGet), fblock, function, timeout: timeout),
              frame.op != bmapOpError else { return nil }
        return frame
    }
}

final class BmapSession: NSObject, IOBluetoothRFCOMMChannelDelegate, BmapLink {
    private var channel: IOBluetoothRFCOMMChannel?
    private var buffer = [UInt8]()
    private var openCompleted = false
    private var openStatus: IOReturn = kIOReturnSuccess
    private var closed = false

    func open(_ device: IOBluetoothDevice, channel channelID: BluetoothRFCOMMChannelID) -> Bool {
        openCompleted = false
        closed = false
        var rawChannel: IOBluetoothRFCOMMChannel?
        guard device.openRFCOMMChannelSync(&rawChannel, withChannelID: channelID, delegate: self) == kIOReturnSuccess,
              let opened = rawChannel else { return false }
        channel = opened
        pump(timeout: 3) { self.openCompleted || opened.isOpen() }
        return opened.isOpen() && openStatus == kIOReturnSuccess
    }

    func request(_ packet: [UInt8], _ fblock: UInt8, _ function: UInt8, timeout: TimeInterval) -> BmapFrame?? {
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

/// Find which ANC control this channel answers, using reads only.
func detectAncControl(_ session: BmapLink) -> BoseAncControl? {
    if let f = session.get(31, 10), f.payload.count >= 5 { return .audioSettings(Array(f.payload.prefix(5))) }
    _ = session.get(0, 1, timeout: 1)    // QC35 answers nothing before this init read
    if let f = session.get(31, 3), let index = f.payload.first { return .mode(index) }
    if let f = session.get(1, 6), let level = f.payload.first { return .anr(level) }
    if let f = session.get(1, 5), f.payload.count >= 3, f.payload[0] >= 2 { return .cnc(level: f.payload[1], max: f.payload[0] - 1) }
    return nil
}

/// Read the control back, polling briefly because some firmware applies changes asynchronously.
func readAncControl(_ session: BmapLink, like control: BoseAncControl) -> BoseAncControl? {
    let deadline = Date().addingTimeInterval(2)
    var last: BoseAncControl?
    repeat {
        switch control {
        case .audioSettings:
            if let f = session.get(31, 10), f.payload.count >= 5 { last = .audioSettings(Array(f.payload.prefix(5))) }
        case .mode:
            if let index = session.get(31, 3)?.payload.first { last = .mode(index) }
        case .anr:
            if let level = session.get(1, 6)?.payload.first { last = .anr(level) }
        case .cnc:
            if let f = session.get(1, 5), f.payload.count >= 3 { last = .cnc(level: f.payload[1], max: f.payload[0] - 1) }
        }
        if last?.isOn != control.isOn { session.pump(timeout: 0.3, until: { false }) } else { break }
    } while Date() < deadline
    return last
}

func writeAncControl(_ session: BmapLink, _ target: BoseAncControl) throws {
    let (fb, fn, op, payload): (UInt8, UInt8, UInt8, [UInt8])
    switch target {
    case .audioSettings(let p): (fb, fn, op, payload) = (31, 10, bmapOpSetGet, p)
    case .mode(let index): (fb, fn, op, payload) = (31, 3, bmapOpStart, [index, 0])
    case .anr(let level): (fb, fn, op, payload) = (1, 6, bmapOpSetGet, [level])
    case .cnc(let level, _):
        // NC700 applies CNC writes but only answers once notifications are on.
        _ = session.request(bmapPacket(9, 2, bmapOpSetGet, bmapNC700Notifications), 9, 2, timeout: 1.5)
        (fb, fn, op, payload) = (1, 5, bmapOpSetGet, [level, 1])
    }
    switch session.request(bmapPacket(fb, fn, op, payload), fb, fn, timeout: 3) {
    case .none:
        throw NativeBoseError.unavailable("Could not send the ANC change.")
    case .some(.none):
        throw NativeBoseError.failed("No response from the headphones after the ANC change.")
    case .some(.some(let ack)) where ack.op == bmapOpError:
        throw NativeBoseError.failed("The headphones rejected the ANC change.")
    default: break
    }
}

/// Flip the detected control and confirm it on the headset. Returns the new on/off state.
func flipAnc(_ session: BmapLink, from current: BoseAncControl) throws -> Bool {
    let target = current.toggled
    try writeAncControl(session, target)
    guard readAncControl(session, like: target)?.isOn == target.isOn else {
        throw NativeBoseError.failed("Bose ANC change could not be verified.")
    }
    return target.isOn
}

func toggleBoseNative(outputName: String? = defaultOutputName()) throws -> String {
    let paired = pairedBluetoothDevices()
    let blocked = bluetoothAccessLooksBlocked(paired)
    guard let device = boseDevice(outputName: outputName, paired: paired) else {
        throw NativeBoseError.unavailable(blocked ? bluetoothBlockedMessage : "No paired Bose headphones found.")
    }
    if !device.isConnected() && !blocked { _ = device.openConnection() }

    var opened = false, queriedSDP = false
    var found: (session: BmapSession, control: BoseAncControl)?
    for channel in bmapChannels {
        let session = BmapSession()
        var ok = session.open(device, channel: channel)
        if !ok && !queriedSDP {
            session.close()
            if blocked { throw NativeBoseError.unavailable(bluetoothBlockedMessage) }
            // macOS may not have registered the headset's services yet: query SDP once and retry.
            queriedSDP = true
            _ = device.performSDPQuery(nil)
            session.pump(timeout: 1.5)
            ok = session.open(device, channel: channel)
        }
        guard ok else { session.close(); continue }
        opened = true
        if let control = detectAncControl(session) { found = (session, control); break }
        session.close()
    }
    guard let (session, current) = found.map({ ($0.session, $0.control) }) else {
        throw NativeBoseError.unavailable(opened ? "ANC setting is not readable on this model." : "Could not open the Bose control channel.")
    }
    defer { session.close() }

    return "Noise Cancellation " + (try flipAnc(session, from: current) ? "ON" : "OFF") + " (Bose)"
}
