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

    @Published var mode: Mode = .wallpapers
    @Published private(set) var scopes: [Scope] = []
    @Published private(set) var scopeIndex = 0
    @Published var selected = 0
    @Published var themeIndex = 0
    @Published private(set) var loading = false
    /// False while the picker animates in or out, true once it's fully open.
    @Published var presented = false

    let store: Store
    var onClose: (() -> Void)?
    private var library: [Wallpaper] = []

    init(store: Store) {
        self.store = store
    }

    var theme: ThemeDef { store.theme }
    var items: [Wallpaper] { scopes.indices.contains(scopeIndex) ? scopes[scopeIndex].items : [] }
    var current: Wallpaper? { items.indices.contains(selected) ? items[selected] : nil }
    var highlightedTheme: ThemeDef { ThemeDef.all[themeIndex] }

    /// How the picker opens and closes: "pop", "fade" or "none" (`pickerAnimation` in config.json).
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
        store.reloadConfig()
        themeIndex = ThemeDef.all.firstIndex { $0.id == store.state.theme } ?? 0
        loading = library.isEmpty
        let root = store.wallpaperRoot
        Task {
            let found = await Task.detached(priority: .userInitiated) { WallpaperScanner.scan(root: root) }.value
            self.library = found
            self.rebuildScopes()
            self.loading = false
        }
    }

    private func rebuildScopes() {
        let theme = store.theme
        let folders = store.config.themeFolders[theme.id] ?? []
        let themed = library.filter { $0.belongs(to: theme, folders: folders) }

        var list = [Scope(id: "theme", title: theme.name, items: themed.isEmpty ? library : themed),
                    Scope(id: "all", title: "All", items: library)]
        let folderNames = Set(library.map(\.topFolder)).filter { !$0.isEmpty }
            .sorted { $0.localizedStandardCompare($1) == .orderedAscending }
        for name in folderNames {
            list.append(Scope(id: "folder:" + name, title: name, items: library.filter { $0.topFolder == name }))
        }
        scopes = list
        selectScope(0)
    }

    // MARK: Moving around

    func move(_ step: Int) {
        switch mode {
        case .wallpapers:
            guard !items.isEmpty else { return }
            selected = min(max(selected + step, 0), items.count - 1)
        case .themes:
            themeIndex = min(max(themeIndex + step, 0), ThemeDef.all.count - 1)
        }
    }

    func nextScope(_ step: Int) {
        guard mode == .wallpapers, !scopes.isEmpty else { return }
        selectScope((scopeIndex + step + scopes.count) % scopes.count)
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
            themeIndex = Int.random(in: 0..<ThemeDef.all.count)
        }
    }

    func toggleMode() {
        mode = mode == .wallpapers ? .themes : .wallpapers
    }

    // MARK: Enter

    func confirm() {
        switch mode {
        case .wallpapers:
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
            store.saveState()
            rebuildScopes()
        }
        onClose?()
    }

    /// The wallpaper a theme uses: the last one you picked for it, otherwise its first matching wallpaper.
    func wallpaper(for theme: ThemeDef) -> URL? {
        if let saved = store.state.wallpapers[theme.id], FileManager.default.fileExists(atPath: saved) {
            return URL(fileURLWithPath: saved)
        }
        let folders = store.config.themeFolders[theme.id] ?? []
        return library.first { $0.belongs(to: theme, folders: folders) }?.url
    }
}
