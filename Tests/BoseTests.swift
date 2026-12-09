import Foundation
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
        precondition(outputGuidance("X", language: "ko-KR").contains("사운드 출력"))
        precondition(outputGuidance("X", language: "en-US").contains("sound output"))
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
        print("Bose tests passed")
    }
}
