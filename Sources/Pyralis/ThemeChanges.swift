// Your own changes on top of the current theme. Pyralis reads back the things a theme sets that you can
// also change yourself: the wallpaper on the main screen, System Settings › Appearance, the OmniShell bar,
// Ghostty, VS Code / VSCodium / Cursor and Obsidian. Each is compared with what picking the theme sets,
// and every difference becomes a `ThemeChange` (flame › Save Changes to <theme>… / Save as New Theme…).
// Only apps a theme changes count (the `applyX` settings), and only ones on this Mac.
// Not read back: the apps Pyralis colours from the theme's palette (Kitty, Starship, fzf, btop, tmux, …),
// Neovim and bat: Pyralis writes their files itself, so there's no choice of yours to find there.
// Costs nothing while idle: this only runs when the flame menu opens (a few small files and settings).

import AppKit

/// One thing that's different from the current theme: what it is now, and what the theme sets.
struct ThemeChange {
    enum Value {
        case wallpaper(URL)
        case appearance(MacLook.Mode)
        case accent(MacColors.Accent?) // nil = Multicolor
        case highlight(MacLook.Highlight)
        case iconStyle(MacLook.IconStyle)
        case iconColor(MacLook.IconColor)
        case omnishell(String)
        case ghostty(String)
        case vscode(Applier.EditorChoice)
        case obsidian(String) // "" = Obsidian's own theme
    }

    let value: Value
    let what: String // "Appearance"
    let now: String  // "Light"
    let was: String  // "Dark"
    /// Something Pyralis can't save (a live or video wallpaper): shown, but left out when saving.
    var note: String? = nil

    /// "Appearance: Light (was Dark)"
    var summary: String { "\(what): \(now) (was \(was))" + (note.map { ". \($0)" } ?? "") }
}

@MainActor
enum ThemeChanges {
    /// What's different from `theme` on this Mac right now.
    static func find(for theme: ThemeDef, store: Store) -> [ThemeChange] {
        let config = store.config
        var changes: [ThemeChange] = []

        // The wallpaper on the main screen (the one with the menu bar), whatever the other Spaces show.
        if let screen = NSScreen.screens.first, let now = NSWorkspace.shared.desktopImageURL(for: screen),
           let expected = wallpaper(for: theme, store: store), !samePath(now, expected) {
            let isPicture = WallpaperScanner.extensions.contains(now.pathExtension.lowercased())
                && FileManager.default.fileExists(atPath: now.path)
            changes.append(ThemeChange(value: .wallpaper(now), what: "Wallpaper",
                                       now: title(of: now), was: title(of: expected),
                                       note: isPicture ? nil : "Live and video wallpapers can't be saved"))
        }

        // System Settings › Appearance.
        let expected = theme.look
        if config.applyAppearance || config.applyMacColors, let now = Appearance.current() {
            if config.applyAppearance, now.mode != expected.mode {
                changes.append(ThemeChange(value: .appearance(now.mode), what: "Appearance",
                                           now: describe(now.mode), was: describe(expected.mode)))
            }
            if config.applyMacColors {
                if now.accent != expected.accent {
                    changes.append(ThemeChange(value: .accent(now.accent), what: "Accent colour",
                                               now: describe(now.accent), was: describe(expected.accent)))
                }
                if !same(now.highlight, expected.highlight) {
                    changes.append(ThemeChange(value: .highlight(now.highlight), what: "Highlight colour",
                                               now: describe(now.highlight), was: describe(expected.highlight)))
                }
                if now.iconStyle != expected.iconStyle {
                    changes.append(ThemeChange(value: .iconStyle(now.iconStyle), what: "Icon & widget style",
                                               now: describe(now.iconStyle), was: describe(expected.iconStyle)))
                }
                // The colour only shows with Tinted, but it's still a setting of its own.
                if !same(now.iconColor, expected.iconColor) {
                    changes.append(ThemeChange(value: .iconColor(now.iconColor), what: "Icon, widget & folder colour",
                                               now: describe(now.iconColor), was: describe(expected.iconColor)))
                }
            }
        }

        // Apps.
        if config.applyBar, let now = Applier.barThemeNow(), now != theme.omnishell {
            changes.append(ThemeChange(value: .omnishell(now), what: "OmniShell bar", now: now, was: theme.omnishell))
        }
        if config.applyGhostty, let now = Applier.ghosttyNow(), let wanted = Applier.ghosttyExpected(for: theme), now != wanted {
            changes.append(ThemeChange(value: .ghostty(now), what: "Ghostty", now: now, was: wanted))
        }
        if config.applyVSCode {
            for choice in Applier.editorChoices(for: theme) where choice.value != choice.expected {
                changes.append(ThemeChange(value: .vscode(choice), what: choice.editor, now: choice.value, was: choice.expected))
            }
        }
        if config.applyObsidian, let now = Applier.obsidianNow() {
            let wanted = theme.obsidian?.name ?? ""
            if now != wanted {
                changes.append(ThemeChange(value: .obsidian(now), what: "Obsidian",
                                           now: now.isEmpty ? "Obsidian's own" : now,
                                           was: wanted.isEmpty ? "Obsidian's own" : wanted))
            }
        }
        return changes
    }

    /// The wallpaper picking `theme` sets: your last pick for it, otherwise the first picture in its folder
    /// (the macOS theme: Sonoma). The same rule as the picker (PickerModel.wallpaper(for:)).
    static func wallpaper(for theme: ThemeDef, store: Store) -> URL? {
        let root = store.wallpaperRoot.standardizedFileURL.path + "/"
        if let saved = store.state.wallpapers[theme.id], saved.hasPrefix(root) || MacWallpapers.contains(saved),
           FileManager.default.fileExists(atPath: saved) {
            return URL(fileURLWithPath: saved)
        }
        if theme.auto {
            return FileManager.default.fileExists(atPath: MacWallpapers.sonoma.path) ? MacWallpapers.sonoma : nil
        }
        return WallpaperScanner.scan(root: store.wallpaperRoot.appendingPathComponent(theme.id, isDirectory: true)).first?.url
    }

    // MARK: Comparing

    private static func samePath(_ a: URL, _ b: URL) -> Bool {
        a.standardizedFileURL.resolvingSymlinksInPath().path == b.standardizedFileURL.resolvingSymlinksInPath().path
    }

    /// Colours read back from macOS can be one step off from what Pyralis wrote (rounding), so close counts.
    private static func sameColor(_ a: String, _ b: String) -> Bool {
        let x = rgbComponents(a), y = rgbComponents(b)
        return [abs(x.red - y.red), abs(x.green - y.green), abs(x.blue - y.blue)].allSatisfy { $0 <= 1.5 / 255 }
    }

    private static func same(_ a: MacLook.Highlight, _ b: MacLook.Highlight) -> Bool {
        switch (a, b) {
        case (.automatic, .automatic): true
        case (.color(let x), .color(let y)): sameColor(x, y)
        default: false
        }
    }

    private static func same(_ a: MacLook.IconColor, _ b: MacLook.IconColor) -> Bool {
        switch (a, b) {
        case (.custom(let x), .custom(let y)): sameColor(x, y)
        default: a == b
        }
    }

    // MARK: In words (the names System Settings uses)

    private static func title(of url: URL) -> String { url.deletingPathExtension().lastPathComponent }

    private static func describe(_ mode: MacLook.Mode) -> String { mode.rawValue.capitalized }

    private static func describe(_ accent: MacColors.Accent?) -> String { accent?.name.capitalized ?? "Multicolor" }

    private static func describe(_ highlight: MacLook.Highlight) -> String {
        switch highlight {
        case .automatic: "Automatic"
        case .color(let hex): hex
        }
    }

    /// System Settings shows Regular as "Default" (light icons) and "Dark", and the others with a Light/Dark/Auto choice.
    static func describe(_ style: MacLook.IconStyle) -> String {
        switch style {
        case .regularAuto: "Default (Auto)"
        case .regularLight: "Default"
        case .regularDark: "Dark"
        case .clearAuto: "Clear (Auto)"
        case .clearLight: "Clear (Light)"
        case .clearDark: "Clear (Dark)"
        case .tintedAuto: "Tinted (Auto)"
        case .tintedLight: "Tinted (Light)"
        case .tintedDark: "Tinted (Dark)"
        }
    }

    private static func describe(_ color: MacLook.IconColor) -> String {
        switch color {
        case .automatic: "Automatic"
        case .named(let n): MacLook.IconColor.savedNames[Int(n)]
        case .custom(let hex): hex
        }
    }
}
