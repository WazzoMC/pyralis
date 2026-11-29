// Pyralis normally has no Dock icon (it lives in the menu bar). While one of its windows is open — the
// welcome window, an update window, About — it shows a Dock icon and a small app menu like any app, so
// the window can't get lost: ⌘Tab, the Dock and window managers (OmniWM) all find it. When the last of
// those windows closes, the icon and the menu go away again. (The picker doesn't count: it's an overlay.)

import AppKit

@MainActor
enum DockIcon {
    /// Which windows are open right now ("welcome", "update", "about").
    private static var reasons: Set<String> = []
    /// What the app menu's "Check for Updates…" does (set by AppDelegate); nil hides that item.
    static var checkForUpdates: (() -> Void)?

    static func show(_ reason: String) {
        guard reasons.insert(reason).inserted, reasons.count == 1 else { return }
        NSApp.mainMenu = makeMenu()
        NSApp.setActivationPolicy(.regular)
        NSApp.activate()
    }

    static func hide(_ reason: String) {
        guard reasons.remove(reason) != nil, reasons.isEmpty else { return }
        NSApp.setActivationPolicy(.accessory)
        NSApp.mainMenu = nil
    }

    static var isShown: Bool { !reasons.isEmpty }

    /// The usual app menu (About, Check for Updates…, Hide, Quit) and a Window menu (⌘M, ⌘W).
    private static func makeMenu() -> NSMenu {
        let main = NSMenu()
        let app = NSMenu(title: "Pyralis")
        app.addItem(Action.item("About Pyralis") { AboutPanel.show() })
        if let checkForUpdates { app.addItem(Action.item("Check for Updates…", checkForUpdates)) }
        app.addItem(.separator())
        app.addItem(NSMenuItem(title: "Hide Pyralis", action: #selector(NSApplication.hide(_:)), keyEquivalent: "h"))
        app.addItem(NSMenuItem(title: "Quit Pyralis", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
        let window = NSMenu(title: "Window")
        window.addItem(NSMenuItem(title: "Minimize", action: #selector(NSWindow.performMiniaturize(_:)), keyEquivalent: "m"))
        window.addItem(NSMenuItem(title: "Close", action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w"))
        for submenu in [app, window] {
            let holder = NSMenuItem()
            holder.submenu = submenu
            main.addItem(holder)
        }
        NSApp.windowsMenu = window
        return main
    }
}

/// The standard Mac About window, opened from the flame menu or the app menu.
@MainActor
enum AboutPanel {
    private static var closeObserver: NSObjectProtocol?

    static func show() {
        let paragraph = NSMutableParagraphStyle()
        paragraph.alignment = .center
        let style: [NSAttributedString.Key: Any] = [.font: NSFont.systemFont(ofSize: 11),
                                                    .foregroundColor: NSColor.secondaryLabelColor,
                                                    .paragraphStyle: paragraph]
        let credits = NSMutableAttributedString(string: "Pick a theme and your whole Mac follows.\n", attributes: style)
        var link = style
        link[.link] = URL(string: "https://github.com/WazzoMC/pyralis")!
        credits.append(NSAttributedString(string: "github.com/WazzoMC/pyralis", attributes: link))
        DockIcon.show("about")
        NSApp.orderFrontStandardAboutPanel(options: [.credits: credits])
        // Hide the Dock icon again when the About window closes.
        guard let panel = NSApp.keyWindow ?? NSApp.windows.last(where: { $0.isVisible && $0 is NSPanel }) else {
            DockIcon.hide("about")
            return
        }
        if let closeObserver { NotificationCenter.default.removeObserver(closeObserver) }
        closeObserver = NotificationCenter.default.addObserver(forName: NSWindow.willCloseNotification, object: panel, queue: .main) { _ in
            MainActor.assumeIsolated { AboutPanel.closed() }
        }
    }

    private static func closed() {
        DockIcon.hide("about")
        if let closeObserver { NotificationCenter.default.removeObserver(closeObserver) }
        closeObserver = nil
    }
}

/// A menu item that runs a closure (menus normally need an object and a method).
final class Action: NSObject {
    private let run: () -> Void
    private init(_ run: @escaping () -> Void) { self.run = run }
    @objc private func runAction() { run() }

    @MainActor
    static func item(_ title: String, _ run: @escaping () -> Void) -> NSMenuItem {
        let action = Action(run)
        let item = NSMenuItem(title: title, action: #selector(runAction), keyEquivalent: "")
        item.target = action
        item.representedObject = action // keeps the Action alive as long as the item
        return item
    }
}
