// Entry point. Pyralis runs in the background (no Dock icon, no window), with a flame in the menu bar,
// and waits for two hotkeys (changeable in config.jsonc):
//   Option+B        → wallpaper picker   (the defaults; config.jsonc can change them)
//   Option+Shift+B  → theme picker
// (Hyper = Caps Lock = Control+Option+Command)
// The very first time, it shows the welcome window before doing anything else.

import AppKit

@main
@MainActor
enum PyralisMain {
    static var delegate: AppDelegate?

    static func main() {
        let app = NSApplication.shared
        let appDelegate = AppDelegate()
        delegate = appDelegate
        app.delegate = appDelegate
        app.setActivationPolicy(.accessory) // background app: no Dock icon
        app.run()
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private let store = Store()
    private var overlay: OverlayController?
    private var hotKeys: HotKeyCenter?
    private var menuBar: MenuBarController?
    private var welcome: WelcomeController?
    private let updates = Updates()
    private var registeredShortcuts: [String] = []
    private var shortcutsWindow: ShortcutsController?
    private var shortcutsPaused = false

    func applicationDidFinishLaunching(_ notification: Notification) {
        store.load()
        // `Pyralis.app/Contents/MacOS/Pyralis --changes [theme id]` prints what's different from the current
        // theme (or that one) (ThemeChanges.swift) and quits, without starting anything else. Handy for testing.
        if let flag = CommandLine.arguments.firstIndex(of: "--changes") {
            let id = CommandLine.arguments.dropFirst(flag + 1).first
            let theme = ThemeDef.all.first { $0.id == id } ?? store.theme
            ThemeLibrary.problems.forEach { print("⚠️ " + $0) }
            let started = Date()
            // `--repeat N`: like opening the flame menu N times, then waits 8 s (to measure memory with `footprint`).
            if let flag = CommandLine.arguments.firstIndex(of: "--repeat"),
               let count = CommandLine.arguments.dropFirst(flag + 1).first.flatMap({ Int($0) }) {
                for _ in 0..<count { autoreleasepool { _ = ThemeChanges.find(for: theme, store: store) } }
                Thread.sleep(forTimeInterval: 8)
            }
            let changes = ThemeChanges.find(for: theme, store: store)
            print(String(format: "(compared in %.0f ms: the work done each time the flame menu opens)", Date().timeIntervalSince(started) * 1000))
            print(changes.isEmpty ? "No changes from \(theme.name)"
                  : "Changes from \(theme.name):\n" + changes.map { "  • " + $0.summary }.joined(separator: "\n"))
            // What flame › Save Changes / Save as New would write (nothing is written here).
            Task {
                print("\nThe theme file it would save:\n" + (await ThemeSaver.fileText(changes, from: theme, name: nil)))
                exit(0)
            }
            return
        }
        // Started from Downloads or the disk image? Offer to move to Applications first (Mover.swift).
        if AppMover.offerMove(store: store) { return } // this copy quits, the one in Applications starts
        let overlay = OverlayController(store: store)
        self.overlay = overlay
        if store.config.showMenuBarIcon {
            menuBar = MenuBarController(store: store, overlay: overlay, updates: updates,
                                        showWelcome: { [weak self] in self?.showWelcome() },
                                        showShortcuts: { [weak self] in self?.showShortcuts() })
        }
        hotKeys = HotKeyCenter()
        registerShortcuts()
        // Changed shortcuts in config.jsonc work as soon as Pyralis reads the file again
        // (when a picker or the menu opens).
        store.onConfigReload = { [weak self] in
            guard let self else { return }
            registerShortcuts()
            updates.setInstallAutomatically(store.config.installUpdatesAutomatically)
        }
        // A quiet update check now, then after waking from sleep (at most daily) and on request (Updates.swift).
        // A downloaded update only installs while nothing of Pyralis is on screen.
        updates.isBusy = { overlay.isOpen || DockIcon.isShown }
        updates.start(installAutomatically: store.config.installUpdatesAutomatically)
        if updates.available { DockIcon.checkForUpdates = { [weak self] in self?.updates.checkNow() } }

        // The macOS theme follows light/dark Auto: when macOS switches, the apps that only take one set
        // of colours (Kitty, Starship, btop, …) get the other flavour. macOS tells us; no timer.
        DistributedNotificationCenter.default().addObserver(
            forName: NSNotification.Name("AppleInterfaceThemeChangedNotification"), object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                // Not after Restore Mac to Before Pyralis: that put your own colours back, until you pick a theme.
                guard let store = self?.store, store.theme.auto, !store.state.restored else { return }
                Applier.followAppearance(store.theme, config: store.config)
            }
        }

        if store.state.welcomeShown {
            startSetup()
        } else {
            // First start: say hello and let the user choose what a theme changes, before any downloads.
            showWelcome()
        }

        // `open Pyralis.app --args --themes` (or --wallpapers, --welcome) opens it straight away (handy for testing).
        if CommandLine.arguments.contains("--themes") {
            overlay.toggle(.themes)
        } else if CommandLine.arguments.contains("--wallpapers") {
            overlay.toggle(.wallpapers)
        } else if CommandLine.arguments.contains("--welcome") {
            showWelcome()
        } else if CommandLine.arguments.contains("--restore") { // the same as flame › Restore Mac to Before Pyralis…
            DispatchQueue.main.async { [store] in Restore.confirmAndRun(store: store) }
        }
    }

    /// The welcome window (first start, or flame › Welcome…). Closing it runs the first-start setup,
    /// which only does something the first time.
    private func showWelcome() {
        if let welcome { welcome.show(); return }
        let welcome = WelcomeController(store: store) { [weak self] in
            self?.welcome = nil
            self?.startSetup()
        }
        self.welcome = welcome
        welcome.show()
    }

    /// flame › Change Shortcuts… (ShortcutRecorder.swift). Destroyed again when it closes.
    private func showShortcuts() {
        if let shortcutsWindow { shortcutsWindow.show(); return }
        let controller = ShortcutsController(store: store, listen: { [weak self] on in self?.listenForShortcuts(on) }) { [weak self] in
            self?.shortcutsWindow = nil
        }
        shortcutsWindow = controller
        controller.show()
    }

    /// Off while the shortcut recorder listens for new keys (else pressing the current shortcut would open
    /// a picker instead of being recorded); on registers them again, with any new ones.
    private func listenForShortcuts(_ on: Bool) {
        shortcutsPaused = !on
        if on {
            registerShortcuts()
        } else {
            hotKeys?.unregisterAll()
            registeredShortcuts = [] // so turning them on again registers them for sure
        }
    }

    /// Things that may download in the background, so they wait for the welcome window on first start.
    private func startSetup() {
        // Creates ~/Pictures/pyralis-wallpapers and downloads the starter wallpapers (until it has worked once).
        WallpaperLibrary.setUp(store: store)
        // Once per app: every theme for the code editors you have (in the background), Neovim's plugin file.
        Applier.prepareEditorThemes(store: store)
    }

    /// (Re-)registers the two shortcuts from config.jsonc. Does nothing if they haven't changed and
    /// both worked last time. Anything that went wrong ends up in store.shortcutProblems (shown in the
    /// flame menu and the picker).
    private func registerShortcuts() {
        guard let hotKeys, let overlay, !shortcutsPaused else { return }
        let config = store.config, defaults = PyralisConfig()
        let wanted = [config.wallpaperShortcut, config.themeShortcut]
        // A shortcut another app had taken is tried again, in case that app has quit since.
        guard wanted != registeredShortcuts || !store.shortcutProblems.isEmpty else { return }
        registeredShortcuts = wanted
        hotKeys.unregisterAll()
        let settings: [(String, String, PickerModel.Mode)] = [
            (config.wallpaperShortcut, defaults.wallpaperShortcut, .wallpapers),
            (config.themeShortcut, defaults.themeShortcut, .themes),
        ]
        var problems: [String] = []
        for (index, (text, fallback, mode)) in settings.enumerated() {
            guard let shortcut = Shortcut.setting(text, default: fallback) else { continue } // "" = no shortcut
            if Shortcut(text) == nil {
                problems.append("Didn't understand the shortcut \"\(text)\", using \(shortcut.symbols)")
            }
            let ok = hotKeys.register(id: UInt32(index + 1), keyCode: shortcut.keyCode, modifiers: shortcut.carbonModifiers) {
                overlay.toggle(mode)
            }
            if !ok { problems.append("\(shortcut.symbols) is already used by another app") }
        }
        if problems != store.shortcutProblems { problems.forEach { NSLog("Pyralis: \($0)") } }
        store.shortcutProblems = problems
    }

    /// Opening Pyralis again while it's running (from Finder, Spotlight or Launchpad) opens the wallpaper
    /// picker, so there's always a way in, even with the menu bar icon hidden. While a window has the Dock
    /// icon showing (DockIcon.swift), clicking it brings that window back instead (also when minimised).
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if DockIcon.isShown { return true }
        overlay?.toggle(.wallpapers)
        return false
    }
}
