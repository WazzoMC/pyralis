// The Pyralis icon in the menu bar and its dropdown menu.
// Costs nothing while idle: the menu is built once, and macOS only wakes Pyralis when you click the icon
// (then `menuNeedsUpdate` re-reads config.json and the theme files and refreshes the shortcuts, any warnings and "Launch at Login").
// Hide the icon with `"showMenuBarIcon": false` in config.json (used the next time Pyralis starts).

import AppKit
import ServiceManagement

@MainActor
final class MenuBarController: NSObject, NSMenuDelegate {
    private let store: Store
    private let overlay: OverlayController
    private let showWelcome: () -> Void
    private let showShortcuts: () -> Void
    private let updates: Updates
    private lazy var updatesItem = item("Check for Updates…", #selector(checkForUpdates))
    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    private let loginItem = NSMenuItem(title: "Launch at Login", action: #selector(toggleLaunchAtLogin), keyEquivalent: "")
    private lazy var wallpaperItem = item("Wallpaper Picker", #selector(openWallpapers))
    private lazy var themeItem = item("Theme Picker", #selector(openThemes))
    /// Warnings at the top of the menu (a typo in config.json or a theme file, a shortcut that didn't work).
    private var problemItems: [NSMenuItem] = []

    init(store: Store, overlay: OverlayController, updates: Updates,
         showWelcome: @escaping () -> Void, showShortcuts: @escaping () -> Void) {
        self.store = store
        self.overlay = overlay
        self.updates = updates
        self.showWelcome = showWelcome
        self.showShortcuts = showShortcuts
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
        menu.addItem(updatesItem)
        menu.addItem(.separator())

        // The shortcuts are shown next to these two (filled in by menuNeedsUpdate).
        menu.addItem(wallpaperItem)
        menu.addItem(themeItem)
        menu.addItem(item("Change Shortcuts…", #selector(openShortcuts)))
        menu.addItem(.separator())
        menu.addItem(item("Open Wallpaper Folder", #selector(openWallpaperFolder)))
        menu.addItem(item("Open Themes Folder", #selector(openThemesFolder)))
        menu.addItem(item("Open Config File", #selector(openConfig)))
        menu.addItem(item("Restore Original Setup…", #selector(restoreOriginal)))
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
        updatesItem.isHidden = !updates.available // builds without update settings (see Updates.swift)
        // Found by an automatic check while installing automatically is off: say so here, never in a popup.
        updatesItem.title = updates.waitingVersion.map { "Update to Pyralis \($0)…" } ?? "Check for Updates…"
        showProblems(in: menu)
    }

    /// Puts the current warnings under the title, each opening config.json when clicked.
    private func showProblems(in menu: NSMenu) {
        problemItems.forEach(menu.removeItem)
        problemItems = []
        let settings = [store.configProblem].compactMap { $0 } + store.shortcutProblems
        let themes = ThemeLibrary.problems
        guard !settings.isEmpty || !themes.isEmpty else { return }
        for (problem, isTheme) in settings.map({ ($0, false) }) + themes.map({ ($0, true) }) {
            let warning = item(problem, isTheme ? #selector(openThemesFolder) : #selector(openConfig))
            warning.image = NSImage(systemSymbolName: "exclamationmark.triangle.fill", accessibilityDescription: "Warning")
            warning.toolTip = isTheme ? "Click to open the themes folder" : "Click to open config.json"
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
    /// Asks first (Restore.swift). After the menu has closed, so the dialog comes to the front.
    @objc private func restoreOriginal() { DispatchQueue.main.async { Restore.confirmAndRun(store: self.store) } }

    /// The welcome window again: shortcuts, which apps a theme changes, Launch at Login.
    @objc private func openWelcome() { showWelcome() }

    /// Record new shortcuts by pressing them (ShortcutRecorder.swift).
    @objc private func openShortcuts() { showShortcuts() }

    @objc private func openWallpaperFolder() {
        try? FileManager.default.createDirectory(at: store.wallpaperRoot, withIntermediateDirectories: true)
        NSWorkspace.shared.open(store.wallpaperRoot)
    }

    /// Your own theme files (~/.config/pyralis/themes/, created if needed). See docs/themes.md.
    @objc private func openThemesFolder() {
        try? FileManager.default.createDirectory(at: ThemeLibrary.userFolder, withIntermediateDirectories: true)
        NSWorkspace.shared.open(ThemeLibrary.userFolder)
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

    @objc private func checkForUpdates() { updates.checkNow() }

    /// The standard Mac About window (DockIcon.swift): version, GitHub link, licence line.
    @objc private func openAbout() { AboutPanel.show() }

    @objc private func quit() {
        NSApp.terminate(nil)
    }
}
