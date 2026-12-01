import AppKit

// Developer aid: `Macmonium --iconset <dir>` writes the app icon images and exits.
if let flag = CommandLine.arguments.firstIndex(of: "--iconset"), CommandLine.arguments.count > flag + 1 {
    AppIcon.writeIconSet(to: CommandLine.arguments[flag + 1])
    exit(0)
}

MainActor.assumeIsolated {
    let app = NSApplication.shared
    let delegate = AppDelegate()
    app.delegate = delegate
    app.setActivationPolicy(.regular)
    withExtendedLifetime(delegate) { app.run() }
}
