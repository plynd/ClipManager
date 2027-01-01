import ApplicationServices
import CoreGraphics
import Combine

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
@MainActor
final class PasteAccess: ObservableObject {
    @Published var trusted = AXIsProcessTrusted()
    @Published var ready = PermissionManager.canPaste(prompt: false)

    func refresh(prompt: Bool = false) {
        ready = PermissionManager.canPaste(prompt: prompt)
        trusted = AXIsProcessTrusted()
    }
}
