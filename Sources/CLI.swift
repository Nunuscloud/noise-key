import Foundation
@main struct CLI {
    static func main() {
        do { let result = try toggleActiveNoise(bose: toggleBoseAuto); playNoiseFeedback(result); print(result) }
        catch let hint as UnsupportedOutput {
            // Not an error: guide the user instead of making the launcher report a failure.
            let message = localizedOutputGuidance(hint.name)
            showOutputGuidance(message)
            print(message)
        }
        catch { fputs(error.localizedDescription + "\n", stderr); exit(1) }
        // After the toggle has finished and been reported, so it never delays the shortcut.
        fflush(stdout)
        if let version = UpdateChecker().newVersionToAnnounce(current: noiseKeyVersion) {
            postNotification(updateNotice(version))
        }
    }
}
