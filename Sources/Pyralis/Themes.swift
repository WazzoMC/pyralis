// What a theme is. The colour themes themselves are files (ThemeFiles.swift reads them, docs/themes.md
// describes the format): the built-in ones in the app (Resources/themes/), your own in
// ~/.config/pyralis/themes/. Only the macOS theme is here in code, because it's behaviour more than
// colours: light/dark on Auto, Apple's own look and macOS's own wallpapers (plus your own in the
// wallpaper folder's macos/). Changes you save into it go in ~/.config/pyralis/themes/macos.json.

import SwiftUI

struct ThemeDef: Identifiable, Hashable {
    let id: String          // the file name ("nord" for nord.json): also its wallpaper folder name and the key in state.json
    let name: String        // shown in the picker
    let omnishell: String   // OmniShell bar theme; "native" = the macOS look
    let ghostty: [String]   // Ghostty theme names to try, first one that exists wins (none: written from `terminal`)
    let background: String  // the picker card and the welcome window
    let surface: String
    let text: String
    let accent: String      // window border start colour
    let accent2: String     // window border end colour
    let swatches: [String]
    let bat: String         // bat theme; "ansi" means "use the terminal's own colours" (for themes bat doesn't ship)
    let vscode: [String]    // VS Code theme names to try, first one that's installed wins
    let vscodeExtension: String? // the extension with those themes, installed the first time it's needed
    let vscodeOpenVSXExtension: String? // the same for VSCodium and Cursor (Open VSX), if it's a different one
    let nvim: String        // Neovim colour scheme
    let nvimPlugin: NeovimPlugin? // the plugin with that colour scheme (nil: built into Neovim or LazyVim)
    let obsidian: ObsidianTheme? // Obsidian community theme (it follows light/dark mode by itself); nil = Obsidian's own
    let mac: MacColors      // macOS accent colour, icon & folder tint, text highlight
    let palette: Palette    // colours for Starship, fzf and btop
    let terminal: TerminalColors // the 16 colours for Kitty, WezTerm, Alacritty (and Ghostty, without a Ghostty theme)
    var light = false       // light theme: macOS light mode, and the light flavour in Ghostty and the other apps
    /// The macOS theme: Apple's own look, and light/dark on Auto (follows the Mac all day) instead of
    /// a fixed mode. Its wallpapers are macOS's own (the picker's macOS tab), so it has no folder.
    var auto = false
    /// Ships with Pyralis. Only these get their VS Code extension and Obsidian theme installed ahead of time;
    /// for your own themes that happens when you pick one.
    var builtIn = true
    /// Dimmed text (`colors.subtext` in a theme file). nil: worked out from text and background, see
    /// `ExportColors` (ColorExports.swift).
    var subtext: String? = nil
    /// The macOS theme only: Ghostty switches between a light and a dark theme with the Mac, and VS Code
    /// between its own light and dark one. Off once you've saved a Ghostty or VS Code theme of your own into
    /// it (`macos.json`, see ThemeLibrary): then that one is used all the time.
    var ghosttyFollowsMac = true
    var vscodeFollowsMac = true

    /// Every theme, A–Z with macOS last (ThemeFiles.swift; read again when a picker or the menu opens).
    static var all: [ThemeDef] { ThemeLibrary.themes }

    /// The theme with that id; Catppuccin if it's gone (a deleted theme file, say).
    static func named(_ id: String) -> ThemeDef {
        let themes = all
        return themes.first { $0.id == id } ?? themes.first { $0.id == "catppuccin" } ?? themes[0]
    }

    /// The macOS theme as one fixed light or dark theme, for apps that can't follow Auto by themselves
    /// (Kitty, Starship, btop, …). Pyralis writes the matching one again when macOS switches.
    /// Any other theme is already fixed and comes back unchanged.
    func flavour(dark: Bool) -> ThemeDef {
        auto && !dark ? .macOSLight : self
    }

    // macOS: the Mac's own look. Light/dark on Auto, Multicolor accent, Default icons, automatic
    // highlight and folder colour, and macOS's own wallpapers (id = the picker's macOS tab).
    // Colours: Apple's system colours, as in Ghostty's "Apple System Colors" theme.
    static let macOS = ThemeDef(
        id: PickerModel.macScopeID, name: "macOS", omnishell: "native", ghostty: ["Apple System Colors"],
        background: "#1E1E1E", surface: "#323232", text: "#FFFFFF", accent: "#0A84FF", accent2: "#BF5AF2",
        swatches: ["#FF453A", "#FF9F0A", "#FFD60A", "#32D74B", "#0A84FF", "#BF5AF2"],
        bat: "ansi", vscode: ["Default Dark Modern"], vscodeExtension: nil, vscodeOpenVSXExtension: nil, nvim: "default", nvimPlugin: nil,
        obsidian: nil,
        mac: MacColors(accent: .blue, tint: "#0A84FF", system: true),
        palette: Palette(base: "#1E1E1E", crust: "#1A1A1A", surface: "#323232", overlay: "#98989D", text: "#FFFFFF",
                         red: "#FF453A", peach: "#FF9F0A", yellow: "#FFD60A", green: "#32D74B", sapphire: "#76D6FF",
                         blue: "#0A84FF", lavender: "#5E5CE6", mauve: "#BF5AF2"),
        terminal: TerminalColors(background: "#1E1E1E", foreground: "#FFFFFF",
                                 cursor: "#98989D", cursorText: "#FFFFFF",
                                 selectionBackground: "#3F638B", selectionForeground: "#FFFFFF",
                                 palette: ["#1A1A1A", "#CC372E", "#26A439", "#CDAC08", "#0869CB", "#9647BF", "#479EC2", "#98989D",
                                           "#464646", "#FF453A", "#32D74B", "#FFD60A", "#0A84FF", "#BF5AF2", "#76D6FF", "#FFFFFF"]),
        auto: true)

    /// The light flavour of the macOS theme. Apple's light system colours, as in Ghostty's
    /// "Apple System Colors Light"; yellow a little deeper so it reads on white.
    static let macOSLight = ThemeDef(
        id: "macos-light", name: "macOS", omnishell: "native", ghostty: ["Apple System Colors Light"],
        background: "#FFFFFF", surface: "#F2F2F7", text: "#1D1D1F", accent: "#007AFF", accent2: "#AF52DE",
        swatches: ["#FF3B30", "#FF9500", "#E5BC00", "#34C759", "#007AFF", "#AF52DE"],
        bat: "ansi", vscode: ["Default Light Modern"], vscodeExtension: nil, vscodeOpenVSXExtension: nil, nvim: "default", nvimPlugin: nil,
        obsidian: nil,
        mac: MacColors(accent: .blue, tint: "#007AFF", system: true),
        palette: Palette(base: "#FFFFFF", crust: "#FFFFFF", surface: "#E5E5EA", overlay: "#8E8E93", text: "#1D1D1F",
                         red: "#FF3B30", peach: "#FF9500", yellow: "#E5BC00", green: "#34C759", sapphire: "#32ADE6",
                         blue: "#007AFF", lavender: "#5856D6", mauve: "#AF52DE"),
        terminal: TerminalColors(background: "#FEFFFF", foreground: "#000000",
                                 cursor: "#98989D", cursorText: "#FFFFFF",
                                 selectionBackground: "#ABD8FF", selectionForeground: "#000000",
                                 palette: ["#1A1A1A", "#CC372E", "#26A439", "#CDAC08", "#0869CB", "#9647BF", "#479EC2", "#98989D",
                                           "#464646", "#FF453A", "#32D74B", "#E5BC00", "#0A84FF", "#BF5AF2", "#69C9F2", "#FFFFFF"]),
        light: true, auto: true)
}

/// macOS colours for a theme (System Settings › Appearance).
struct MacColors: Hashable {
    /// "Color": macOS only offers these, so it's the closest one. The numbers are what macOS saves.
    enum Accent: Int, CaseIterable {
        case graphite = -1, red, orange, yellow, green, blue, purple, pink

        /// The name used in theme files ("purple").
        var name: String { String(describing: self) }

        /// From a theme file ("Purple" works too).
        init?(name: String) {
            guard let match = Self.allCases.first(where: { $0.name == name.lowercased() }) else { return nil }
            self = match
        }

        /// The one closest to a colour, by its hue (greys → graphite).
        static func closest(to hex: String) -> Accent {
            let c = rgbComponents(hex)
            let high = max(c.red, c.green, c.blue), low = min(c.red, c.green, c.blue)
            guard high > 0, (high - low) / high > 0.18 else { return .graphite }
            var hue: Double
            switch high {
            case c.red: hue = (c.green - c.blue) / (high - low)
            case c.green: hue = 2 + (c.blue - c.red) / (high - low)
            default: hue = 4 + (c.red - c.green) / (high - low)
            }
            hue = (hue * 60 + 360).truncatingRemainder(dividingBy: 360)
            switch hue {
            case ..<15: return .red
            case ..<42: return .orange
            case ..<70: return .yellow
            case ..<165: return .green
            case ..<255: return .blue
            case ..<295: return .purple
            case ..<345: return .pink
            default: return .red
            }
        }
    }
    let accent: Accent
    /// "Icon, widget & folder color": any colour works here, so it's the theme's own.
    /// The text highlight colour is mixed from it and the theme's background.
    /// Apps that take one accent colour (Zen, lazygit, eza) use it too.
    let tint: String
    /// Apple's defaults instead: Multicolor accent, automatic highlight, Default icon style and
    /// automatic folder colour (the macOS theme). `accent` and `tint` then only matter for the apps.
    var system = false

    // Set in a theme file (`macos.appearance` …) or saved from your Mac; nil = the default, see `ThemeDef.look`.
    var multicolor: Bool? = nil
    var appearance: MacLook.Mode? = nil
    var highlight: MacLook.Highlight? = nil
    var iconStyle: MacLook.IconStyle? = nil
    var iconColor: MacLook.IconColor? = nil
}

/// Everything a theme sets in System Settings › Appearance, with the defaults filled in.
/// `ThemeDef.look` works it out; Applier.swift writes it, and it's what Pyralis compares your Mac against.
struct MacLook: Hashable {
    enum Mode: String, CaseIterable { case light, dark, auto }

    /// "Highlight color": Automatic follows the accent colour.
    enum Highlight: Hashable {
        case automatic
        case color(String) // "#RRGGBB"

        /// In theme files: "automatic" or "#RRGGBB".
        var setting: String {
            switch self {
            case .automatic: "automatic"
            case .color(let hex): hex
            }
        }
    }

    /// "Icon & widget style". macOS saves one of nine names: Regular, Clear or Tinted, each Automatic,
    /// Light or Dark (System Settings' "Default" and "Dark" buttons are both Regular). The numbers are
    /// SkyLight's (checked on macOS 27); theme files write them as "tinted-auto" and so on.
    enum IconStyle: UInt32, CaseIterable {
        case regularAuto, regularLight, regularDark, clearAuto, clearLight, clearDark, tintedAuto, tintedLight, tintedDark

        private static let families = ["regular", "clear", "tinted"], modes = ["auto", "light", "dark"]
        /// In theme files: "tinted-auto".
        var name: String { "\(Self.families[Int(rawValue) / 3])-\(Self.modes[Int(rawValue) % 3])" }
        /// What macOS saves (AppleIconAppearanceTheme): "TintedAutomatic".
        var savedName: String {
            Self.families[Int(rawValue) / 3].capitalized + ["Automatic", "Light", "Dark"][Int(rawValue) % 3]
        }
        init?(name: String) {
            guard let match = Self.allCases.first(where: { $0.name == name.lowercased() }) else { return nil }
            self = match
        }
        init?(savedName: String) {
            guard let match = Self.allCases.first(where: { $0.savedName == savedName }) else { return nil }
            self = match
        }
    }

    /// "Icon, widget & folder color" (one setting; System Settings shows it as the folder colour too).
    enum IconColor: Hashable {
        case automatic
        case named(UInt32)  // SkyLight's numbers: 1 = Hardware (the Mac's own colour), 2–9 = Red … Graphite
        case custom(String) // "Other": any "#RRGGBB"

        /// SkyLight's list, in order (0 = Automatic, 10 = Other). Also what macOS saves (AppleIconAppearanceTintColor).
        static let savedNames = ["Automatic", "Hardware", "Red", "Orange", "Yellow", "Green", "Blue", "Purple", "Pink", "Graphite", "Other"]

        var number: UInt32 {
            switch self {
            case .automatic: 0
            case .named(let n): n
            case .custom: 10
            }
        }

        /// From a theme file: "automatic", "hardware", "red" … "graphite", or "#RRGGBB" (checked by the caller).
        init?(setting: String) {
            if setting.hasPrefix("#") { self = .custom(setting.uppercased()); return }
            guard let index = Self.savedNames.firstIndex(where: { $0.lowercased() == setting.lowercased() }),
                  index < 10 else { return nil }
            self = index == 0 ? .automatic : .named(UInt32(index))
        }

        /// The other way round, for writing theme files.
        var setting: String {
            switch self {
            case .automatic: "automatic"
            case .named(let n): Self.savedNames[Int(n)].lowercased()
            case .custom(let hex): hex
            }
        }
    }

    var mode: Mode
    var accent: MacColors.Accent? // nil = Multicolor
    var highlight: Highlight
    var iconStyle: IconStyle
    var iconColor: IconColor
}

extension ThemeDef {
    /// What this theme sets in System Settings › Appearance. Anything the theme file doesn't say:
    /// light/dark from `light` (Auto for the macOS theme), the accent closest to the tint, the highlight
    /// mixed from the tint and the background, and icons Tinted + Auto in the theme's own colour
    /// (only Tinted shows a colour). The macOS theme: Apple's own defaults.
    var look: MacLook {
        let m = mac
        let multicolor = m.multicolor ?? m.system
        let highlight = m.highlight ?? (m.system ? .automatic : .color(mixHex(palette.base, m.tint, 0.35)))
        return MacLook(mode: m.appearance ?? (auto ? .auto : light ? .light : .dark),
                       accent: multicolor ? nil : m.accent,
                       highlight: highlight,
                       iconStyle: m.iconStyle ?? (m.system ? .regularAuto : .tintedAuto),
                       iconColor: m.iconColor ?? (m.system ? .automatic : .custom(m.tint)))
    }
}

/// An Obsidian community theme: its name (also its folder name in <vault>/.obsidian/themes/) and the
/// GitHub repo its manifest.json and theme.css come from. Without a repo (a theme saved from a vault when
/// its repo couldn't be found) it's only used in vaults that already have it.
struct ObsidianTheme: Hashable, Codable {
    let name: String
    let repo: String?
}

/// A Neovim plugin with colour schemes: its GitHub repo ("rebelot/kanagawa.nvim") and, if lazy.nvim's
/// own name for it would be unclear ("neovim"), a better one.
struct NeovimPlugin: Hashable {
    let repo: String
    let name: String?
}

/// The colours Pyralis hands to terminal apps (Starship, fzf, btop). They're named after
/// Catppuccin's colours because your Starship prompt already uses those names.
/// Light themes use their light flavour here, so `crust` (the text on coloured prompt blocks) is light too.
struct Palette: Hashable, Codable {
    let base: String        // background
    let crust: String       // text on coloured blocks
    let surface: String     // selected line
    let overlay: String     // borders, dimmed text
    let text: String
    let red, peach, yellow, green, sapphire, blue, lavender, mauve: String

    /// Every colour with its name, in a fixed order (for writing config files).
    var named: [(name: String, hex: String)] {
        [("base", base), ("crust", crust), ("surface", surface), ("overlay", overlay), ("text", text),
         ("red", red), ("peach", peach), ("yellow", yellow), ("green", green), ("sapphire", sapphire),
         ("blue", blue), ("lavender", lavender), ("mauve", mauve)]
    }
}

/// The 16 terminal colours (+ background, cursor, selection), for terminals that don't come with themes
/// of their own (Kitty, WezTerm, Alacritty), and for Ghostty when it has no theme of that name.
/// The built-in themes' ones come from the matching Ghostty themes (iTerm2-Color-Schemes, MIT licence).
struct TerminalColors: Hashable {
    let background, foreground, cursor, cursorText, selectionBackground, selectionForeground: String
    let palette: [String] // ANSI colours 0–15
}

/// "#RRGGBB" → red/green/blue between 0 and 1.
func rgbComponents(_ hex: String) -> (red: Double, green: Double, blue: Double) {
    let digits = hex.trimmingCharacters(in: CharacterSet(charactersIn: "#"))
    var value: UInt64 = 0
    Scanner(string: digits).scanHexInt64(&value)
    return (Double((value >> 16) & 0xFF) / 255, Double((value >> 8) & 0xFF) / 255, Double(value & 0xFF) / 255)
}

/// Two "#RRGGBB" colours mixed: 0 = all `a`, 1 = all `b`. Gives "#RRGGBB" back.
func mixHex(_ a: String, _ b: String, _ amount: Double) -> String {
    let x = rgbComponents(a), y = rgbComponents(b)
    func channel(_ from: Double, _ to: Double) -> Int { Int(((from + (to - from) * amount) * 255).rounded()) }
    return String(format: "#%02X%02X%02X", channel(x.red, y.red), channel(x.green, y.green), channel(x.blue, y.blue))
}

extension Color {
    init(hex: String) {
        let c = rgbComponents(hex)
        self.init(.sRGB, red: c.red, green: c.green, blue: c.blue, opacity: 1)
    }
}
