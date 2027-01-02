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
    func show(_ view: ContentView) {
        let mouse = NSEvent.mouseLocation

        let screen = NSScreen.screens.first {
            $0.frame.contains(mouse)
        }

        guard let screen = screen ?? NSScreen.main else { return }

        let host = NSHostingView(
            rootView: view.background(
                .regularMaterial,
                in: RoundedRectangle(cornerRadius: 16)
            )
        )

        contentView = host

        let size = host.fittingSize
        let area = screen.visibleFrame.insetBy(dx: 8, dy: 8)
        let gap: CGFloat = 10

        var x = mouse.x + gap
        var y = mouse.y - size.height - gap

        if x + size.width > area.maxX {
            x = mouse.x - size.width - gap
        }

        if y < area.minY {
            y = mouse.y + gap
        }

        x = max(area.minX, min(x, area.maxX - size.width))
        y = max(area.minY, min(y, area.maxY - size.height))

        let frame = NSRect(
            origin: NSPoint(x: x, y: y),
            size: size
        )

        setFrame(frame, display: true)
        makeKeyAndOrderFront(nil)
    }
}
