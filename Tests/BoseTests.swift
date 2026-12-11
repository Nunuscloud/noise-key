import Foundation

/// Replays a recorded exchange; each sent packet must match the next step.
final class ScriptedLink: BmapLink {
    private var steps: [(send: String, reply: String?)]
    private(set) var mismatch: String?
    var finished: Bool { steps.isEmpty && mismatch == nil }
    init(_ steps: [(String, String?)]) { self.steps = steps.map { (send: $0.0, reply: $0.1) } }

    func request(_ packet: [UInt8], _ fblock: UInt8, _ function: UInt8, timeout: TimeInterval) -> BmapFrame?? {
        let sent = packet.map { String(format: "%02x", $0) }.joined(separator: " ")
        guard let step = steps.first, step.send == sent else {
            mismatch = mismatch ?? "unexpected send: \(sent), expected: \(steps.first?.send ?? "nothing")"
            return .some(nil)
        }
        steps.removeFirst()
        let bytes = step.reply.map { $0.split(separator: " ").map { UInt8($0, radix: 16)! } }
        return .some(bytes.flatMap { bmapReply($0, fblock, function) })
    }
    func pump(timeout: TimeInterval, until done: () -> Bool) {}
}

func replayToggle(_ steps: [(String, String?)]) throws -> Bool {
    let link = ScriptedLink(steps)
    defer { precondition(link.finished, link.mismatch ?? "exchange not finished") }
    guard let control = detectAncControl(link) else { throw NativeBoseError.unavailable("not detected") }
    return try flipAnc(link, from: control)
}

@main struct Tests {
    static func main() throws {
        for initial in ["on", "off"] {
            var state = initial
            var calls = [[String]]()
            let result = try toggleBose { args in
                calls.append(args)
                if args.count == 2 { state = args[1] }
                return state
            }
            let target = initial == "on" ? "off" : "on"
            precondition(state == target && calls == [["anc"], ["anc", target]])
            precondition(result.contains(target.uppercased()))
        }
        do {
            _ = try toggleBose { _ in "unsupported" }
            fatalError("Unsupported device accepted")
        } catch {}
        do {
            _ = try toggleBose { _ in "on" }
            fatalError("Unverified write accepted")
        } catch {}
        // Output routing: speakers are a hint, not a failure; headsets dispatch correctly.
        do {
            _ = try toggleActiveNoise(outputName: { "MacBook Pro 스피커" }, bose: { "bose" }, airPods: { "airpods" })
            fatalError("Speakers accepted as headset")
        } catch let hint as UnsupportedOutput {
            precondition(hint.name == "MacBook Pro 스피커")
        }
        let boseRoute = try toggleActiveNoise(outputName: { "Bose QC Ultra" }, bose: { "bose" }, airPods: { "airpods" })
        precondition(boseRoute == "bose")
        let airPodsRoute = try toggleActiveNoise(outputName: { "누누의 AirPods" }, bose: { "bose" }, airPods: { "airpods" })
        precondition(airPodsRoute == "airpods")
        precondition(localizedOutputGuidance("X", language: "ko-KR").contains("사운드 출력"))
        precondition(localizedOutputGuidance("X", language: "en-US").contains("sound output"))
        precondition(boseInterpreter(shebang: "#!/usr/bin/env python3") == ["/usr/bin/env", "python3"])
        precondition(boseInterpreter(shebang: "#!/Users/n/.local/pipx/venvs/pybmap/bin/python") == ["/Users/n/.local/pipx/venvs/pybmap/bin/python"])
        precondition(boseInterpreter(shebang: "#!/bin/bash") == nil)
        // BMAP framing (native Bose path)
        precondition(bmapPacket(31, 10, bmapOpGet) == [31, 10, 1, 0])
        precondition(bmapPacket(31, 10, bmapOpSetGet, [5, 0, 0, 1, 1]) == [31, 10, 2, 5, 5, 0, 0, 1, 1])
        let stream: [UInt8] = [1, 1, 3, 1, 9] + [31, 10, 3, 5, 5, 0, 0, 1, 0] + [31, 10, 3, 5]
        precondition(bmapFrames(stream).count == 2)
        precondition(bmapReply(stream, 31, 10)?.payload == [5, 0, 0, 1, 0])
        precondition(bmapReply([31, 10, 4, 1, 3], 31, 10)?.op == bmapOpError)
        precondition(bmapReply([1, 1, 3, 1, 9], 31, 10) == nil)
        let controls: [BoseAncControl] = [.audioSettings([5, 0, 0, 1, 1]), .audioSettings([5, 0, 0, 1, 0]),
                                          .mode(0), .mode(1), .mode(3), .anr(1), .anr(0), .anr(3),
                                          .cnc(level: 0, max: 10), .cnc(level: 10, max: 10), .cnc(level: 5, max: 10)]
        for c in controls {
            precondition(c.toggled.isOn != c.isOn, "\(c) did not flip")
            precondition(c.toggled.toggled.isOn == c.isOn)
        }
        precondition(BoseAncControl.audioSettings([5, 0, 0, 1, 1]).toggled == .audioSettings([5, 0, 0, 1, 0]))  // only anc_toggle changes
        precondition(BoseAncControl.mode(3).toggled == .mode(1) && BoseAncControl.mode(1).toggled == .mode(0))
        precondition(BoseAncControl.anr(3).toggled == .anr(0) && BoseAncControl.anr(0).toggled == .anr(1))
        precondition(BoseAncControl.cnc(level: 5, max: 10).toggled == .cnc(level: 10, max: 10))
        // From bosectl hardware reports; * = synthetic reply.
        let qcUltra2 = try replayToggle([
            ("1f 0a 01 00", "1f 0a 03 05 05 00 00 01 01"),
            ("1f 0a 02 05 05 00 00 01 00", "1f 0a 03 05 05 00 00 01 00"),
            ("1f 0a 01 00", "1f 0a 03 05 05 00 00 01 00")])
        precondition(qcUltra2 == false)
        let qc45 = try replayToggle([
            ("1f 0a 01 00", "1f 0a 04 01 04"),             // FuncNotSupp
            ("00 01 01 00", "00 01 03 01 00"),             // * init reply
            ("1f 03 01 00", "1f 03 03 01 00"),             // Quiet
            ("1f 03 05 02 01 00", "1f 03 06 00"),          // * RESULT
            ("1f 03 01 00", "1f 03 03 01 01")])
        precondition(qc45 == false)
        let prince = try replayToggle([                    // channel 8/9, async mode switch
            ("1f 0a 01 00", "1f 0a 04 01 04"),
            ("00 01 01 00", "00 01 03 01 00"),             // *
            ("1f 03 01 00", "1f 03 03 01 01"),             // Aware
            ("1f 03 05 02 00 00", "1f 03 07 00"),          // PROCESSING
            ("1f 03 01 00", "1f 03 03 01 01"),             // not applied yet
            ("1f 03 01 00", "1f 03 03 01 00")])
        precondition(prince == true)
        let qc35 = try replayToggle([
            ("1f 0a 01 00", nil),                          // silent before init
            ("00 01 01 00", "00 01 03 01 00"),             // *
            ("1f 03 01 00", "1f 03 04 01 03"),             // FblockNotSupp
            ("01 06 01 00", "01 06 03 02 01 0f"),          // high (* capability byte)
            ("01 06 02 01 00", "01 06 03 02 00 0f"),
            ("01 06 01 00", "01 06 03 02 00 0f")])
        precondition(qc35 == false)
        let nc700 = try replayToggle([
            ("1f 0a 01 00", "1f 0a 04 01 03"),
            ("00 01 01 00", "00 01 03 01 00"),             // *
            ("1f 03 01 00", "1f 03 04 01 03"),
            ("01 06 01 00", "01 06 04 01 04"),
            ("01 05 01 00", "01 05 03 03 0b 00 01"),       // step 0 of 10
            ("09 02 02 05 01 00 05 02 37", "09 02 03 00"), // * notifications on
            ("01 05 02 02 0a 01", "01 05 03 03 0b 0a 01"), // * reply
            ("01 05 01 00", "01 05 03 03 0b 0a 01")])
        precondition(nc700 == false)
        do {                                               // nothing answers: no write is sent
            let link = ScriptedLink([("1f 0a 01 00", "1f 0a 04 01 03"), ("00 01 01 00", nil),
                                     ("1f 03 01 00", "1f 03 04 01 03"), ("01 06 01 00", "01 06 04 01 04"),
                                     ("01 05 01 00", "01 05 04 01 04")])
            precondition(detectAncControl(link) == nil && link.finished)
        }
        do {                                               // a rejected write is a hard failure
            _ = try replayToggle([("1f 0a 01 00", "1f 0a 04 01 04"), ("00 01 01 00", nil),
                                  ("1f 03 01 00", "1f 03 03 01 00"), ("1f 03 05 02 01 00", "1f 03 04 01 06")])
            fatalError("Rejected write accepted")
        } catch NativeBoseError.failed {}
        // Update check
        precondition(isNewerVersion("0.3.1", than: "0.3.0"))
        precondition(isNewerVersion("v1.0", than: "0.9.9"))
        precondition(!isNewerVersion("0.3.0", than: "0.3.0"))
        precondition(!isNewerVersion("0.2.9", than: "0.3.0"))
        let stateFile = FileManager.default.temporaryDirectory.appendingPathComponent("nk-update-\(UUID().uuidString).json")
        var clock = Date(timeIntervalSince1970: 1_000_000)
        var fetches = 0
        var checker = UpdateChecker(stateURL: stateFile, now: { clock }, fetchLatest: { fetches += 1; return "0.3.1" }, disabled: false)
        precondition(checker.newVersionToAnnounce(current: "0.3.0") == "0.3.1")      // first sighting announced
        precondition(checker.newVersionToAnnounce(current: "0.3.0") == nil && fetches == 1)  // within a day: no fetch
        clock = clock.addingTimeInterval(25 * 3600)
        precondition(checker.newVersionToAnnounce(current: "0.3.0") == nil && fetches == 2)  // same release not re-announced
        precondition(checker.knownNewerVersion(current: "0.3.0") == "0.3.1")
        precondition(checker.knownNewerVersion(current: "0.3.1") == nil)
        checker.disabled = true
        precondition(checker.newVersionToAnnounce(current: "0.0.1") == nil)
        try? FileManager.default.removeItem(at: stateFile)
        // Listening-mode labels: every shipped language, either row order, legacy and ambiguous labels.
        let loctable = "/System/Library/CoreServices/ControlCenter.app/Contents/Resources/ListeningMode.loctable"
        var languages = 0
        for case let (lang as String, table as [String: Any]) in NSDictionary(contentsOfFile: loctable) ?? [:] {
            let keys = ["Off", "Transparency", "Adaptive", "Conversation Awareness", "Noise Cancellation"]
            let names = keys.map { k -> String in
                let v = table[k]
                return v as? String ?? ((v as? [String: Any])?["NSStringDeviceSpecificRuleType"] as? [String: String])?["other"] ?? k
            }
            guard table["Off"] != nil else { continue }
            languages += 1
            for rows in [names.map { [$0] }, names.reversed().map { [$0] }] {
                let off = listeningModeRow("Off", rows).map { rows[$0][0] }, anc = listeningModeRow("Noise Cancellation", rows).map { rows[$0][0] }
                precondition(off == names[0] && anc == names[4], "\(lang): off=\(off ?? "-") anc=\(anc ?? "-")")
            }
        }
        precondition(languages >= 30, "ListeningMode.loctable missing or unreadable")
        precondition(listeningModeRow("Off", [["노이즈 캔슬링"], ["끄기"]]) == 1)
        precondition(listeningModeRow("Noise Cancellation", [["Off"], ["Noise Cancellation, selected"]]) == 1)
        precondition(listeningModeRow("Off", [["Offline A"], ["Offline B"]]) == nil)
        print("Bose tests passed")
    }
}
