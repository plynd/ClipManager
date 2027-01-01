import AppKit
import SwiftUI

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSPopoverDelegate {

    private var statusItem: NSStatusItem!
    private let popover = NSPopover()
    private let clipboardMonitor = ClipboardMonitor()
    private var outsideClickMonitor: Any?
    private var lastExternalApp: NSRunningApplication?
    private var pasteTarget: NSRunningApplication?

    func applicationDidFinishLaunching(_ notification: Notification) {
        guard ProcessInfo.processInfo.environment[
                "XCODE_RUNNING_FOR_PREVIEWS"
            ] == nil else { return }
        
        NSApp.setActivationPolicy(.accessory)
        clipboardMonitor.start()

        statusItem = NSStatusBar.system.statusItem(
            withLength: NSStatusItem.squareLength
        )

        statusItem.button?.image = NSImage(
            systemSymbolName: "clipboard",
            accessibilityDescription: "ClipManager"
        )

        statusItem.button?.target = self
        statusItem.button?.action = #selector(togglePopover)

        popover.contentViewController = NSHostingController(
            rootView: ContentView(
                monitor: clipboardMonitor,
                onSelect: { [weak self] item in
                    self?.paste(item)
                }
            )
        )

        popover.behavior = .transient
        popover.delegate = self
        
        NSWorkspace.shared.notificationCenter.addObserver(
            self,
            selector: #selector(rememberExternalApp(_:)),
            name: NSWorkspace.didActivateApplicationNotification,
            object: nil
        )

        rememberExternalApp(nil)

        let status = GlobalHotKey.start { [weak self] in
            self?.togglePopover()
        }

        if status != 0 {
            NSLog("ClipManager: shortcut registration failed (%d)", status)
        }
    }

    func applicationWillTerminate(_ notification: Notification) {
        GlobalHotKey.stop()
    }
    
    @objc private func rememberExternalApp(_ notification: Notification?) {
        guard let app = NSWorkspace.shared.frontmostApplication,
              app.processIdentifier != ProcessInfo.processInfo.processIdentifier
        else { return }

        lastExternalApp = app
    }

    @objc private func togglePopover() {
        guard let button = statusItem.button else { return }

        rememberExternalApp(nil)
        pasteTarget = lastExternalApp
        
        if popover.isShown {
            popover.performClose(nil)
        } else {
            popover.show(
                relativeTo: button.bounds,
                of: button,
                preferredEdge: .minY
            )
            monitorOutsideClicks()
        }
        
    }
    
    private func paste(_ item: ClipboardItem) {
        clipboardMonitor.copy(item)

        let target = pasteTarget
        let changeCount = NSPasteboard.general.changeCount

        popover.performClose(nil)

        PasteService.paste(
            into: target,
            changeCount: changeCount
        )
    }
    
    private func monitorOutsideClicks() {
        guard outsideClickMonitor == nil else { return }

        outsideClickMonitor = NSEvent.addGlobalMonitorForEvents(
            matching: [.leftMouseDown, .rightMouseDown, .otherMouseDown]
        ) { [weak self] _ in
            guard let self else { return }

            Task { @MainActor in
                self.popover.performClose(nil)
            }
        }
    }

    func popoverDidClose(_ notification: Notification) {
        if let monitor = outsideClickMonitor {
            NSEvent.removeMonitor(monitor)
            outsideClickMonitor = nil
        }
    }
}
