import AppKit
import Carbon.HIToolbox
import SwiftUI

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private let scale = Scale()
    private var window: NSWindow?
    private var keyMonitor: Any?

    func applicationDidFinishLaunching(_ notification: Notification) {
        // Only ever starts when you open it — never reopened after a restart or login.
        NSApp.disableRelaunchOnLogin()
        NSApp.mainMenu = makeMenu()

        let host = NSHostingController(rootView: ScaleView(scale: scale))
        host.sizingOptions = []   // the window keeps exactly the design's size
        let window = NSWindow(contentViewController: host)
        window.styleMask = [.titled, .closable, .miniaturizable, .fullSizeContentView]
        window.titlebarAppearsTransparent = true
        window.titleVisibility = .hidden
        window.title = "WeighPad"
        window.isRestorable = false
        window.backgroundColor = NSColor(red: 0.04, green: 0.07, blue: 0.1, alpha: 1)
        window.setFrame(NSRect(origin: window.frame.origin, size: ScaleView.size), display: false)
        window.center()
        window.makeKeyAndOrderFront(nil)
        self.window = window
        NSApp.activate(ignoringOtherApps: true)

        // Space zeroes the scale again and Esc stops — keys can't be pressed by the object.
        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let self else { return event }
            return self.handle(event)
        }
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }

    func applicationWillTerminate(_ notification: Notification) {
        scale.stop()
    }

    // WeighPad only listens to the trackpad while it's the front app.
    func applicationDidBecomeActive(_ notification: Notification) { scale.setActive(true) }
    func applicationDidResignActive(_ notification: Notification) { scale.setActive(false) }

    private func handle(_ event: NSEvent) -> NSEvent? {
        guard scale.isOn, event.modifierFlags.intersection([.command, .control, .option]).isEmpty else { return event }
        switch Int(event.keyCode) {
        case kVK_Escape:
            scale.stop()
            return nil
        case kVK_Space:
            scale.zero()
            return nil
        default:
            return event
        }
    }

    private func makeMenu() -> NSMenu {
        let menu = NSMenu()
        let appItem = NSMenuItem()
        menu.addItem(appItem)
        let appMenu = NSMenu()
        appMenu.addItem(withTitle: "About WeighPad", action: #selector(NSApplication.orderFrontStandardAboutPanel(_:)), keyEquivalent: "")
        appMenu.addItem(.separator())
        appMenu.addItem(withTitle: "Hide WeighPad", action: #selector(NSApplication.hide(_:)), keyEquivalent: "h")
        appMenu.addItem(.separator())
        appMenu.addItem(withTitle: "Quit WeighPad", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        appItem.submenu = appMenu

        let windowItem = NSMenuItem()
        menu.addItem(windowItem)
        let windowMenu = NSMenu(title: "Window")
        windowMenu.addItem(withTitle: "Minimize", action: #selector(NSWindow.performMiniaturize(_:)), keyEquivalent: "m")
        windowMenu.addItem(withTitle: "Close", action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")
        windowItem.submenu = windowMenu
        return menu
    }
}
