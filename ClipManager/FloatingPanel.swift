import AppKit
import SwiftUI

final class FloatingPanel: NSPanel {

    override var canBecomeKey: Bool {
        true
    }

    var onDismiss: (() -> Void)?

    override func cancelOperation(_ sender: Any?) {
        onDismiss?()
    }

    override func keyDown(with event: NSEvent) {
        if event.keyCode == 53 {
            onDismiss?()
        } else {
            super.keyDown(with: event)
        }
    }
}