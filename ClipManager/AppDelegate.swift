import AppKit
import SwiftUI

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSPopoverDelegate {

    private var statusItem: NSStatusItem!
    private let popover = NSPopover()
    private lazy var panel: FloatingPanel = {
        let panel = FloatingPanel(
            contentRect: .zero,
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )

        panel.level = .floating
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.hidesOnDeactivate = false

        panel.collectionBehavior = [
            .moveToActiveSpace,
            .fullScreenAuxiliary
        ]

        panel.onDismiss = { [weak self] in
            self?.dismissClipboard()
        }

        return panel
    }()
    private let clipboardMonitor = ClipboardMonitor()
    private var outsideClickMonitor: Any?
    private var escapeMonitor: Any?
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
            self?.togglePanel()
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
        if panel.isVisible {
            dismissClipboard()
        }
        
        guard let button = statusItem.button else { return }

        rememberExternalApp(nil)
        pasteTarget = lastExternalApp
        
        if popover.isShown {
            popover.performClose(nil)
        } else {
            NSApp.activate()

            popover.show(
                relativeTo: button.bounds,
                of: button,
                preferredEdge: .minY
            )
            monitorOutsideClicks()
        }
        
    }
    
    private func paste(_ item: ClipboardItem) {
        guard let changeCount = clipboardMonitor.copy(item) else {
            NSSound.beep()
            return
        }

        let target = pasteTarget

        dismissClipboard()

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
                self.dismissClipboard()
            }
        }
    }

    func popoverDidShow(_ notification: Notification) {
        popover.contentViewController?.view.window?.makeKey()

        guard escapeMonitor == nil else { return }

        escapeMonitor = NSEvent.addLocalMonitorForEvents(
            matching: .keyDown
        ) { [weak self] event in
            guard let self,
                  self.popover.isShown,
                  event.keyCode == 53
            else { return event }

            self.popover.performClose(nil)
            return nil
        }
    }

    func popoverDidClose(_ notification: Notification) {
        if let monitor = escapeMonitor {
            NSEvent.removeMonitor(monitor)
            escapeMonitor = nil
        }

        stopMonitoring()
    }

    private func togglePanel() {
        if panel.isVisible || popover.isShown {
            dismissClipboard()
            return
        }

        rememberExternalApp(nil)
        pasteTarget = lastExternalApp

        panel.show(
            ContentView(monitor: clipboardMonitor) { [weak self] item in
                self?.paste(item)
            }
        )

        if panel.isVisible {
            monitorOutsideClicks()
        }
    }

    private func dismissClipboard() {
        if popover.isShown {
            popover.performClose(nil)
        }

        panel.orderOut(nil)
        panel.contentView = nil

        stopMonitoring()
    }

    private func stopMonitoring() {
        guard !panel.isVisible, !popover.isShown else { return }

        if let monitor = outsideClickMonitor {
            NSEvent.removeMonitor(monitor)
            outsideClickMonitor = nil
        }
    }
}
