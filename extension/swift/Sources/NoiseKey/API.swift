import Foundation
import RaycastSwiftMacros

/// Prints as its message (thrown errors reach TypeScript via `print(error)`).
struct ToggleError: Error, CustomStringConvertible {
    let description: String
}

@raycast func toggleNoiseCancellation() throws -> String {
    do {
        return try toggleActiveNoise(bose: { try toggleBoseNative() })
    } catch let hint as UnsupportedOutput {
        return outputGuidance(hint.name)
    } catch NativeBoseError.unavailable(let reason), NativeBoseError.failed(let reason) {
        throw ToggleError(description: reason)
    } catch {
        throw ToggleError(description: error.localizedDescription)
    }
}
