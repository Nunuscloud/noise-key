import Foundation
@main struct CLI {
    static func main() {
        do { let result = try toggleActiveNoise(); playNoiseFeedback(result); print(result) }
        catch { fputs(error.localizedDescription + "\n", stderr); exit(1) }
    }
}
