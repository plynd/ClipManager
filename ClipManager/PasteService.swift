import AppKit
import CoreGraphics

@MainActor
enum PasteService {
    static func paste(
        into target: NSRunningApplication?,
        changeCount: Int
    ) {
        guard let target, !target.isTerminated,
              PermissionManager.canPaste(prompt: false)
        else { return }

        target.activate(options: [])

        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(200))

            guard NSWorkspace.shared.frontmostApplication?
                .processIdentifier == target.processIdentifier,
                  NSPasteboard.general.changeCount == changeCount
            else { return }

            let keyDown = CGEvent(
                keyboardEventSource: nil,
                virtualKey: 9,
                keyDown: true
            )

            let keyUp = CGEvent(
                keyboardEventSource: nil,
                virtualKey: 9,
                keyDown: false
            )

            keyDown?.flags = .maskCommand
            keyUp?.flags = .maskCommand

            keyDown?.post(tap: .cghidEventTap)
            keyUp?.post(tap: .cghidEventTap)
        }
    }
}
