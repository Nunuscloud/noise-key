import Foundation
@main struct CLI {
    static func main() {
        do { print(try toggleActiveNoise()) }
        catch { fputs(error.localizedDescription + "\n", stderr); exit(1) }
    }
}
