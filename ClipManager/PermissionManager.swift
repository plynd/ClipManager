import ApplicationServices
import CoreGraphics

@MainActor
enum PermissionManager {
    static func canPaste(prompt: Bool) -> Bool {
        let key = kAXTrustedCheckOptionPrompt
            .takeUnretainedValue() as String

        let options = [key: prompt] as CFDictionary

        return AXIsProcessTrustedWithOptions(options)
            && CGPreflightPostEventAccess()
    }
}
