// The Pyralis icon in the menu bar and its dropdown menu.
// Costs nothing while idle: the menu is built once, and macOS only wakes Pyralis when you click the icon
// (then `menuNeedsUpdate` re-reads config.json and refreshes the shortcuts, any warnings and "Launch at Login").
// Hide the icon with `"showMenuBarIcon": false` in config.json (used the next time Pyralis starts).

import AppKit
import ServiceManagement

@MainActor
final class MenuBarController: NSObject, NSMenuDelegate {
    private let store: Store
    private let overlay: OverlayController
    private let showWelcome: () -> Void
    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    private let loginItem = NSMenuItem(title: "Launch at Login", action: #selector(toggleLaunchAtLogin), keyEquivalent: "")
    private lazy var wallpaperItem = item("Wallpaper Picker", #selector(openWallpapers))
    private lazy var themeItem = item("Theme Picker", #selector(openThemes))
    /// Warnings at the top of the menu (a typo in config.json, a shortcut that didn't work).
    private var problemItems: [NSMenuItem] = []

    init(store: Store, overlay: OverlayController, showWelcome: @escaping () -> Void) {
        self.store = store
        self.overlay = overlay
        self.showWelcome = showWelcome
        super.init()
        if let button = statusItem.button {
            let image = NSImage(systemSymbolName: "flame", accessibilityDescription: "Pyralis")
            image?.isTemplate = true // follows the menu bar's light/dark colour
            button.image = image
        }
        statusItem.menu = makeMenu()
    }

    private func makeMenu() -> NSMenu {
        let menu = NSMenu()
        menu.delegate = self

        menu.addItem(item("About Pyralis", #selector(openAbout)))
        menu.addItem(.separator())

        // The shortcuts are shown next to these two (filled in by menuNeedsUpdate).
        menu.addItem(wallpaperItem)
        menu.addItem(themeItem)
        menu.addItem(.separator())
        menu.addItem(item("Open Wallpaper Folder", #selector(openWallpaperFolder)))
        menu.addItem(item("Open Config File", #selector(openConfig)))
        menu.addItem(.separator())
        menu.addItem(item("Welcome…", #selector(openWelcome)))
        loginItem.target = self
        menu.addItem(loginItem)
        menu.addItem(.separator())
        menu.addItem(item("Quit Pyralis", #selector(quit), key: "q", modifiers: .command))
        return menu
    }

    private func item(_ title: String, _ action: Selector, key: String = "", modifiers: NSEvent.ModifierFlags = []) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: key)
        item.keyEquivalentModifierMask = modifiers
        item.target = self
        return item
    }

    // Called right before the menu opens.
    func menuNeedsUpdate(_ menu: NSMenu) {
        store.reloadConfig() // also registers changed shortcuts (AppDelegate listens)
        show(Shortcut.setting(store.config.wallpaperShortcut, default: PyralisConfig().wallpaperShortcut), on: wallpaperItem)
        show(Shortcut.setting(store.config.themeShortcut, default: PyralisConfig().themeShortcut), on: themeItem)
        loginItem.state = SMAppService.mainApp.status == .enabled ? .on : .off
        showProblems(in: menu)
    }

    /// Puts the current warnings under the title, each opening config.json when clicked.
    private func showProblems(in menu: NSMenu) {
        problemItems.forEach(menu.removeItem)
        problemItems = []
        let problems = [store.configProblem].compactMap { $0 } + store.shortcutProblems
        guard !problems.isEmpty else { return }
        for problem in problems {
            let warning = item(problem, #selector(openConfig))
            warning.image = NSImage(systemSymbolName: "exclamationmark.triangle.fill", accessibilityDescription: "Warning")
            warning.toolTip = "Click to open config.json"
            problemItems.append(warning)
        }
        problemItems.append(.separator())
        for (offset, item) in problemItems.enumerated() { menu.insertItem(item, at: 2 + offset) } // below the title
    }

    private func show(_ shortcut: Shortcut?, on item: NSMenuItem) {
        item.keyEquivalent = shortcut?.key ?? ""
        item.keyEquivalentModifierMask = shortcut?.modifiers ?? []
    }

    // The picker opens after the menu has closed, so it gets the keyboard.
    @objc private func openWallpapers() { DispatchQueue.main.async { self.overlay.toggle(.wallpapers) } }
    @objc private func openThemes() { DispatchQueue.main.async { self.overlay.toggle(.themes) } }

    /// The welcome window again: shortcuts, which apps a theme changes, Launch at Login.
    @objc private func openWelcome() { showWelcome() }

    @objc private func openWallpaperFolder() {
        try? FileManager.default.createDirectory(at: store.wallpaperRoot, withIntermediateDirectories: true)
        NSWorkspace.shared.open(store.wallpaperRoot)
    }

    /// Opens config.json in the app that opens .json files, or TextEdit if there isn't one.
    @objc private func openConfig() {
        let file = Paths.configFile
        if NSWorkspace.shared.urlForApplication(toOpen: file) != nil {
            NSWorkspace.shared.open(file)
        } else if let textEdit = NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.apple.TextEdit") {
            NSWorkspace.shared.open([file], withApplicationAt: textEdit, configuration: NSWorkspace.OpenConfiguration())
        }
    }

    /// Adds or removes Pyralis in System Settings › General › Login Items.
    @objc private func toggleLaunchAtLogin() {
        let service = SMAppService.mainApp
        do {
            if service.status == .enabled {
                try service.unregister()
            } else {
                try service.register()
            }
        } catch {
            NSLog("Pyralis: couldn't change Launch at Login (\(error))")
        }
        // macOS may want you to allow it in System Settings first.
        if service.status == .requiresApproval {
            SMAppService.openSystemSettingsLoginItems()
        }
    }

    /// The standard Mac About window: icon, name, version (from the VERSION file, via Info.plist), a link
    /// to the project page and the licence line. Like every window, it only exists while it's open.
    @objc private func openAbout() {
        let paragraph = NSMutableParagraphStyle()
        paragraph.alignment = .center
        let style: [NSAttributedString.Key: Any] = [.font: NSFont.systemFont(ofSize: 11),
                                                    .foregroundColor: NSColor.secondaryLabelColor,
                                                    .paragraphStyle: paragraph]
        let credits = NSMutableAttributedString(string: "Pick a theme and your whole Mac follows.\n", attributes: style)
        var link = style
        link[.link] = URL(string: "https://github.com/WazzoMC/pyralis")!
        credits.append(NSAttributedString(string: "github.com/WazzoMC/pyralis", attributes: link))
        NSApp.activate()
        NSApp.orderFrontStandardAboutPanel(options: [.credits: credits])
    }

    @objc private func quit() {
        NSApp.terminate(nil)
    }
}
