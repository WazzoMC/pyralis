// Entry point. Pyralis runs in the background (no Dock icon, no window), with a flame in the menu bar,
// and waits for two hotkeys (changeable in config.json):
//   Hyper+B        → wallpaper picker
//   Hyper+Shift+B  → theme picker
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
    private var registeredShortcuts: [String] = []

    func applicationDidFinishLaunching(_ notification: Notification) {
        store.load()
        // Started from Downloads or the disk image? Offer to move to Applications first (Mover.swift).
        if AppMover.offerMove(store: store) { return } // this copy quits, the one in Applications starts
        let overlay = OverlayController(store: store)
        self.overlay = overlay
        if store.config.showMenuBarIcon {
            menuBar = MenuBarController(store: store, overlay: overlay) { [weak self] in self?.showWelcome() }
        }
        hotKeys = HotKeyCenter()
        registerShortcuts()
        // Changed shortcuts in config.json work as soon as Pyralis reads the file again
        // (when a picker or the menu opens).
        store.onConfigReload = { [weak self] in self?.registerShortcuts() }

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

    /// Things that may download in the background, so they wait for the welcome window on first start.
    private func startSetup() {
        // Creates ~/Pictures/pyralis-wallpapers and downloads the starter wallpapers (until it has worked once).
        WallpaperLibrary.setUp(store: store)
        // Once per app: every theme for the code editors you have (in the background), Neovim's plugin file.
        Applier.prepareEditorThemes(store: store)
    }

    /// (Re-)registers the two shortcuts from config.json. Does nothing if they haven't changed and
    /// both worked last time. Anything that went wrong ends up in store.shortcutProblems (shown in the
    /// flame menu and the picker).
    private func registerShortcuts() {
        guard let hotKeys, let overlay else { return }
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
    /// picker, so there's always a way in, even with the menu bar icon hidden.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        overlay?.toggle(.wallpapers)
        return false
    }
}
