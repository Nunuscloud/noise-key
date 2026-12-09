import Foundation
@main struct CLI {
    static func main() {
        do { let result = try toggleActiveNoise(); playNoiseFeedback(result); print(result) }
        catch let hint as UnsupportedOutput {
            // Not an error: guide the user instead of making the launcher report a failure.
            let message = hint.localizedDescription
            showOutputGuidance(message)
            print(message)
        }
        catch { fputs(error.localizedDescription + "\n", stderr); exit(1) }
    }
}
