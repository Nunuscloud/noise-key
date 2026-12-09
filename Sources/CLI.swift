import Foundation
@main struct CLI {
    static func main() {
        do { print(try toggleNoise()) }
        catch { fputs(error.localizedDescription + "\n", stderr); exit(1) }
    }
}
