import AppKit
import Carbon.HIToolbox
import SwiftUI

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate {
    private let harmonium = Harmonium()
    private var window: NSWindow?
    private var keyMonitor: Any?

    func applicationDidFinishLaunching(_ notification: Notification) {
        // Only ever starts when you open it — never reopened after a restart or login.
        NSApp.disableRelaunchOnLogin()
        NSApp.mainMenu = makeMenu()

        let host = NSHostingController(rootView: HarmoniumView(model: harmonium))
        host.sizingOptions = []   // the window keeps exactly the design's size
        let window = NSWindow(contentViewController: host)
        window.styleMask = [.titled, .closable, .miniaturizable, .fullSizeContentView]
        window.titlebarAppearsTransparent = true
        window.titleVisibility = .hidden
        window.title = "Macmonium"
        window.isRestorable = false
        window.backgroundColor = NSColor(red: 0.09, green: 0.04, blue: 0.06, alpha: 1)
        // The design fills the whole window, title bar included.
        window.setFrame(NSRect(origin: window.frame.origin, size: HarmoniumView.size), display: false)
        window.delegate = self
        window.center()
        window.makeKeyAndOrderFront(nil)
        self.window = window
        NSApp.activate(ignoringOtherApps: true)

        // The keyboard plays the harmonium while the window is in front.
        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: [.keyDown, .keyUp]) { [weak self] event in
            guard let self else { return event }
            return self.handle(event)
        }
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }

    func applicationWillTerminate(_ notification: Notification) {
        harmonium.stop()
    }

    func windowDidBecomeKey(_ notification: Notification) { harmonium.setFocused(true) }
    func windowDidResignKey(_ notification: Notification) { harmonium.setFocused(false) }

    /// Returns nil for keys the harmonium uses, so they don't also type or beep.
    private func handle(_ event: NSEvent) -> NSEvent? {
        let code = event.keyCode
        if event.type == .keyUp {
            let wasNote = harmonium.keyUp(code)
            return wasNote || harmonium.isPlaying ? nil : event
        }
        // ⌘, ⌃ and ⌥ shortcuts (⌘Q, ⌘W, ⌘H…) work as usual.
        if !event.modifierFlags.intersection([.command, .control, .option]).isEmpty { return event }
        if code == UInt16(kVK_Escape), harmonium.isPlaying {
            harmonium.stop()
            return nil
        }
        if event.isARepeat {
            return harmonium.isPlaying || KeyMap.notes[code] != nil ? nil : event
        }
        if harmonium.keyDown(code) { return nil }
        return harmonium.isPlaying ? nil : event   // other keys do nothing while playing
    }

    private func makeMenu() -> NSMenu {
        let menu = NSMenu()
        let appItem = NSMenuItem()
        menu.addItem(appItem)
        let appMenu = NSMenu()
        appMenu.addItem(withTitle: "About Macmonium", action: #selector(NSApplication.orderFrontStandardAboutPanel(_:)), keyEquivalent: "")
        appMenu.addItem(.separator())
        appMenu.addItem(withTitle: "Hide Macmonium", action: #selector(NSApplication.hide(_:)), keyEquivalent: "h")
        appMenu.addItem(.separator())
        appMenu.addItem(withTitle: "Quit Macmonium", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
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
