// The picker's brain: which wallpapers are shown, which one is selected,
// and what happens when you press Enter.

import AppKit
import SwiftUI

@MainActor
final class PickerModel: ObservableObject {
    enum Mode { case wallpapers, themes }

    struct Scope: Identifiable, Equatable {
        let id: String
        let title: String
        let items: [Wallpaper]
    }

    /// The last tab: macOS's own downloaded wallpapers, plus a "More in System Settings" card at the end.
    /// Also the macOS theme's id (Themes.swift), which is read off the main thread too.
    nonisolated static let macScopeID = "macos"

    @Published var mode: Mode = .wallpapers
    @Published private(set) var scopes: [Scope] = []
    @Published private(set) var scopeIndex = 0
    @Published var selected = 0
    @Published var themeIndex = 0
    /// The themes, as read when the picker opened (theme files can change while it's closed).
    @Published private(set) var themes: [ThemeDef] = ThemeDef.all
    @Published private(set) var loading = false
    /// True while the starter wallpapers are downloading (first start only).
    @Published var downloading = false
    /// True if the starter download didn't work last time (it's tried again whenever the picker opens).
    @Published var downloadFailed = false
    /// False while the picker animates in or out, true once it's fully open.
    @Published var presented = false
    /// A typo in config.jsonc or a theme file, or a shortcut that didn't work, shown above the key hints.
    @Published private(set) var problem: String?
    /// The keys from config.jsonc (`pickerKeys`), read again each time a picker opens.
    @Published private(set) var keys = PickerKeys(PickerKeys.defaults)
    /// With `minimalPicker` on: true for a moment after ↑/↓, so you see which folder you're in.
    /// The tabs stay hidden otherwise, unless the mouse is near them (OverlayRoot).
    @Published private(set) var tabsFlash = false
    private var tabsHide: Task<Void, Never>?

    let store: Store
    var onClose: (() -> Void)?
    private var library: [Wallpaper] = []
    private var macLibrary: [Wallpaper] = []

    init(store: Store) {
        self.store = store
    }

    var theme: ThemeDef { store.theme }
    var items: [Wallpaper] { scopes.indices.contains(scopeIndex) ? scopes[scopeIndex].items : [] }
    var current: Wallpaper? { items.indices.contains(selected) ? items[selected] : nil }
    var isMacScope: Bool { scopes.indices.contains(scopeIndex) && scopes[scopeIndex].id == Self.macScopeID }
    /// How many cards the open tab shows (the macOS tab has the extra System Settings card).
    var cardCount: Int { items.count + (isMacScope ? 1 : 0) }
    /// Is the "More in System Settings" card selected?
    var onSettingsCard: Bool { isMacScope && selected == items.count }
    var highlightedTheme: ThemeDef { themes.indices.contains(themeIndex) ? themes[themeIndex] : store.theme }

    /// How the picker opens and closes: "pop", "fade" or "none" (`pickerAnimation` in config.jsonc).
    /// With "Reduce motion" on, the pop becomes a plain fade.
    var openStyle: String {
        let style = store.config.pickerAnimation
        if style == "none" { return "none" }
        if style == "fade" || NSWorkspace.shared.accessibilityDisplayShouldReduceMotion { return "fade" }
        return "pop"
    }

    // MARK: Opening

    func prepare(_ mode: Mode) {
        self.mode = mode
        tabsHide?.cancel()
        tabsFlash = false
        store.reloadConfig() // also reads the theme files again
        themes = ThemeDef.all
        problem = store.problems.first
        keys = PickerKeys(store.config.pickerKeys)
        themeIndex = themes.firstIndex { $0.id == store.state.theme } ?? 0
        WallpaperLibrary.setUp(store: store) // re-creates missing theme folders, retries a failed download
        downloading = WallpaperLibrary.downloading
        downloadFailed = WallpaperLibrary.downloadFailed
        rescan()
    }

    /// Looks through the wallpaper folder again (when the picker opens and when a download finishes).
    func rescan() {
        loading = library.isEmpty
        let root = store.wallpaperRoot
        Task {
            let (found, mac) = await Task.detached(priority: .userInitiated) {
                (WallpaperScanner.scan(root: root), MacWallpapers.scan())
            }.value
            self.library = found
            self.macLibrary = mac
            self.rebuildScopes()
            self.loading = false
        }
    }

    /// One tab per theme folder: the current theme first, then the other themes A–Z, then macOS.
    /// The macOS theme's tab is the macOS one, so with that theme on, macOS comes first instead.
    private func rebuildScopes() {
        let current = store.theme
        let others = themes.filter { $0.id != current.id && !$0.auto }
            .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
        let byTheme = Dictionary(grouping: library, by: \.themeID)
        // The macOS tab: your own pictures in the wallpaper folder's macos/ first, then macOS's own.
        let mac = Scope(id: Self.macScopeID, title: "macOS", items: (byTheme[Self.macScopeID] ?? []) + macLibrary)
        let themeTabs = others.map { Scope(id: $0.id, title: $0.name, items: byTheme[$0.id] ?? []) }
        scopes = current.auto
            ? [mac] + themeTabs
            : [Scope(id: current.id, title: current.name, items: byTheme[current.id] ?? [])] + themeTabs + [mac]
        selectScope(0)
    }

    /// The folder of the tab that's open, as you'd type it ("~/Pictures/pyralis-wallpapers/dracula").
    var currentFolder: String {
        let id = scopes.indices.contains(scopeIndex) ? scopes[scopeIndex].id : ""
        return (store.config.wallpaperRoot as NSString).appendingPathComponent(id)
    }

    // MARK: Moving around

    func move(_ step: Int) {
        switch mode {
        case .wallpapers:
            guard cardCount > 0 else { return }
            selected = min(max(selected + step, 0), cardCount - 1)
        case .themes:
            themeIndex = min(max(themeIndex + step, 0), themes.count - 1)
        }
    }

    func nextScope(_ step: Int) {
        guard mode == .wallpapers, !scopes.isEmpty else { return }
        selectScope((scopeIndex + step + scopes.count) % scopes.count)
        if store.config.minimalPicker { flashTabs() }
    }

    /// Shows the folder tabs, then hides them 2.5 s after the last ↑/↓. One sleeping task, no timer:
    /// each press cancels the previous one and starts the countdown again.
    private func flashTabs() {
        tabsFlash = true
        tabsHide?.cancel()
        tabsHide = Task { [weak self] in
            try? await Task.sleep(for: .seconds(2.5))
            guard !Task.isCancelled else { return }
            self?.tabsFlash = false
        }
    }

    func selectScope(_ index: Int) {
        guard scopes.indices.contains(index) else { return }
        scopeIndex = index
        let desktop = NSScreen.main.flatMap { NSWorkspace.shared.desktopImageURL(for: $0)?.path }
        let saved = store.state.wallpapers[store.theme.id]
        selected = items.firstIndex(where: { $0.url.path == desktop })
            ?? items.firstIndex(where: { $0.url.path == saved })
            ?? 0
    }

    func random() {
        switch mode {
        case .wallpapers:
            guard items.count > 1 else { return }
            selected = Int.random(in: 0..<items.count)
        case .themes:
            themeIndex = Int.random(in: 0..<themes.count)
        }
    }

    func toggleMode() {
        mode = mode == .wallpapers ? .themes : .wallpapers
    }

    // MARK: Enter

    func confirm() {
        switch mode {
        case .wallpapers:
            if onSettingsCard {
                onClose?() // close first, so System Settings ends up in front
                NSWorkspace.shared.open(MacWallpapers.settings)
                return
            }
            guard let wallpaper = current else { return }
            Applier.setWallpaper(wallpaper.url, config: store.config)
            store.state.wallpapers[store.theme.id] = wallpaper.url.path
            store.saveState()
        case .themes:
            let theme = highlightedTheme
            Applier.apply(theme, config: store.config)
            if let wallpaper = wallpaper(for: theme) {
                Applier.setWallpaper(wallpaper, config: store.config)
                store.state.wallpapers[theme.id] = wallpaper.path
            }
            store.state.theme = theme.id
            store.state.restored = false
            store.saveState()
            rebuildScopes()
        }
        onClose?()
    }

    /// The wallpaper a theme uses: the last one you picked for it, otherwise its first matching wallpaper.
    /// (Remembered wallpapers from outside the wallpaper folder and macOS's own, e.g. old ones, are ignored.)
    func wallpaper(for theme: ThemeDef) -> URL? {
        let root = store.wallpaperRoot.standardizedFileURL.path + "/"
        if let saved = store.state.wallpapers[theme.id], saved.hasPrefix(root) || MacWallpapers.contains(saved),
           FileManager.default.fileExists(atPath: saved) {
            return URL(fileURLWithPath: saved)
        }
        if theme.auto { // the macOS theme: Sonoma, or else the first of macOS's own
            return FileManager.default.fileExists(atPath: MacWallpapers.sonoma.path) ? MacWallpapers.sonoma : macLibrary.first?.url
        }
        return library.first { $0.themeID == theme.id }?.url
    }
}
