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
            precondition(state == target && calls == [["anc"], ["anc", target], ["anc"]])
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
        print("Bose tests passed")
    }
}
