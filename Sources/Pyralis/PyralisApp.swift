// Entry point. Pyralis runs in the background (no Dock icon, no window)
// and waits for two hotkeys:
//   Hyper+B        → wallpaper picker
//   Hyper+Shift+B  → theme picker
// (Hyper = Caps Lock = Control+Option+Command)

import AppKit
import Carbon.HIToolbox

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

    func applicationDidFinishLaunching(_ notification: Notification) {
        store.load()
        let overlay = OverlayController(store: store)
        self.overlay = overlay
        if store.config.showMenuBarIcon {
            menuBar = MenuBarController(store: store, overlay: overlay)
        }
        // First start: creates ~/Pictures/pyralis-wallpapers and downloads the starter wallpapers.
        WallpaperLibrary.setUp(store: store)
        // Once per app: every theme for the code editors you have (in the background), Neovim's plugin file.
        Applier.prepareEditorThemes(store: store)

        let keys = HotKeyCenter()
        let hyper = UInt32(cmdKey | optionKey | controlKey)
        let wallpapers = keys.register(id: 1, keyCode: UInt32(kVK_ANSI_B), modifiers: hyper) {
            overlay.toggle(.wallpapers)
        }
        let themes = keys.register(id: 2, keyCode: UInt32(kVK_ANSI_B), modifiers: hyper | UInt32(shiftKey)) {
            overlay.toggle(.themes)
        }
        if !wallpapers || !themes {
            NSLog("Pyralis: a hotkey could not be registered (another app may already use it)")
        }
        hotKeys = keys

        // `open Pyralis.app --args --themes` opens a picker straight away (handy for testing).
        if CommandLine.arguments.contains("--themes") {
            overlay.toggle(.themes)
        } else if CommandLine.arguments.contains("--wallpapers") {
            overlay.toggle(.wallpapers)
        }
    }

    /// Opening Pyralis again while it's running (from Finder, Spotlight or Launchpad) opens the wallpaper
    /// picker, so there's always a way in, even with the menu bar icon hidden.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        overlay?.toggle(.wallpapers)
        return false
    }
}
