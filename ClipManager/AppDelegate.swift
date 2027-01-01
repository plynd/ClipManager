import AppKit
import SwiftUI
import CoreGraphics
import ApplicationServices

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSPopoverDelegate {

    private var statusItem: NSStatusItem!
    private let popover = NSPopover()
    private let clipboardMonitor = ClipboardMonitor()
    private var outsideClickMonitor: Any?
    private var lastExternalApp: NSRunningApplication?
    private var pasteTarget: NSRunningApplication?

    func applicationDidFinishLaunching(_ notification: Notification) {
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

        guard let target, !target.isTerminated else {
            return
        }

        let key = kAXTrustedCheckOptionPrompt
            .takeUnretainedValue() as String

        let options = [key: true] as CFDictionary
        let trusted = AXIsProcessTrustedWithOptions(options)

        guard trusted, CGPreflightPostEventAccess() else {
            return
        }

        target.activate(options: [])

        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(200))

            guard NSWorkspace.shared.frontmostApplication?.processIdentifier
                    == target.processIdentifier,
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
