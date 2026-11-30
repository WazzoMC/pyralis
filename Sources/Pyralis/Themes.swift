// The themes Pyralis knows about. Each one matches a theme that ships with
// OmniShell (the bar), plus the colours used for borders and previews and
// the Ghostty theme name(s) to try.

import SwiftUI

struct ThemeDef: Identifiable, Hashable {
    let id: String          // OmniShell theme name, also the theme's wallpaper folder name and the key in config/state files
    let name: String        // shown in the picker
    let ghostty: [String]   // Ghostty theme names to try, first one that exists wins
    let background: String
    let surface: String
    let text: String
    let accent: String      // window border start colour
    let accent2: String     // window border end colour
    let swatches: [String]
    let bat: String         // bat theme; "ansi" means "use the terminal's own colours" (for themes bat doesn't ship)
    let vscode: [String]    // VS Code theme names to try, first one that's installed wins
    let vscodeExtension: String? // the extension with those themes, installed the first time it's needed
    let nvim: String        // Neovim colour scheme
    let obsidian: ObsidianTheme? // Obsidian community theme (it follows light/dark mode by itself); nil = Obsidian's own
    let mac: MacColors      // macOS accent colour, icon & folder tint, text highlight
    let palette: Palette    // colours for Starship, fzf and btop
    var light = false       // light theme: macOS light mode, and the light flavour in Ghostty and the other apps
    /// The macOS theme: Apple's own look, and light/dark on Auto (follows the Mac all day) instead of
    /// a fixed mode. Its wallpapers are macOS's own (the picker's macOS tab), so it has no folder.
    var auto = false

    static func named(_ id: String) -> ThemeDef {
        all.first { $0.id == id } ?? all[0]
    }

    /// The macOS theme as one fixed light or dark theme, for apps that can't follow Auto by themselves
    /// (Kitty, Starship, btop, …). Pyralis writes the matching one again when macOS switches.
    /// Any other theme is already fixed and comes back unchanged.
    func flavour(dark: Bool) -> ThemeDef {
        auto && !dark ? .macOSLight : self
    }

    /// The light flavour of the macOS theme (the one in `all` is the dark one). Apple's light system colours,
    /// as in Ghostty's "Apple System Colors Light"; yellow a little deeper so it reads on white.
    static let macOSLight = ThemeDef(
        id: "macos-light", name: "macOS", ghostty: ["Apple System Colors Light"],
        background: "#FFFFFF", surface: "#F2F2F7", text: "#1D1D1F", accent: "#007AFF", accent2: "#AF52DE",
        swatches: ["#FF3B30", "#FF9500", "#E5BC00", "#34C759", "#007AFF", "#AF52DE"],
        bat: "ansi", vscode: ["Default Light Modern"],
        vscodeExtension: nil, nvim: "default",
        obsidian: nil,
        mac: MacColors(accent: .blue, tint: "#007AFF", system: true),
        palette: Palette(base: "#FFFFFF", crust: "#FFFFFF", surface: "#E5E5EA", overlay: "#8E8E93", text: "#1D1D1F",
                         red: "#FF3B30", peach: "#FF9500", yellow: "#E5BC00", green: "#34C759", sapphire: "#32ADE6",
                         blue: "#007AFF", lavender: "#5856D6", mauve: "#AF52DE"),
        light: true, auto: true)

    static let all: [ThemeDef] = [
        ThemeDef(id: "catppuccin", name: "Catppuccin", ghostty: ["Catppuccin Mocha"],
                 background: "#1E1E2E", surface: "#313244", text: "#CDD6F4", accent: "#CBA6F7", accent2: "#89B4FA",
                 swatches: ["#F38BA8", "#FAB387", "#F9E2AF", "#A6E3A1", "#89B4FA", "#CBA6F7"],
                 bat: "Catppuccin Mocha", vscode: ["Catppuccin Mocha"],
                 vscodeExtension: "catppuccin.catppuccin-vsc", nvim: "catppuccin-mocha",
                 obsidian: ObsidianTheme(name: "Catppuccin", repo: "catppuccin/obsidian"),
                 mac: MacColors(accent: .purple, tint: "#CBA6F7"),
                 palette: Palette(base: "#1E1E2E", crust: "#11111B", surface: "#313244", overlay: "#6C7086", text: "#CDD6F4",
                                  red: "#F38BA8", peach: "#FAB387", yellow: "#F9E2AF", green: "#A6E3A1", sapphire: "#74C7EC",
                                  blue: "#89B4FA", lavender: "#B4BEFE", mauve: "#CBA6F7")),
        ThemeDef(id: "tokyo-night", name: "Tokyo Night", ghostty: ["TokyoNight", "Tokyo Night", "tokyonight"],
                 background: "#1A1B26", surface: "#292E42", text: "#C0CAF5", accent: "#7AA2F7", accent2: "#BB9AF7",
                 swatches: ["#F7768E", "#FF9E64", "#E0AF68", "#9ECE6A", "#7AA2F7", "#BB9AF7"],
                 bat: "ansi", vscode: ["Tokyo Night"],
                 vscodeExtension: "enkia.tokyo-night", nvim: "tokyonight-night",
                 obsidian: ObsidianTheme(name: "Tokyo Night", repo: "tcmmichaelb139/obsidian-tokyonight"),
                 mac: MacColors(accent: .blue, tint: "#7AA2F7"),
                 palette: Palette(base: "#1A1B26", crust: "#16161E", surface: "#292E42", overlay: "#565F89", text: "#C0CAF5",
                                  red: "#F7768E", peach: "#FF9E64", yellow: "#E0AF68", green: "#9ECE6A", sapphire: "#7DCFFF",
                                  blue: "#7AA2F7", lavender: "#BB9AF7", mauve: "#9D7CD8")),
        ThemeDef(id: "gruvbox", name: "Gruvbox", ghostty: ["Gruvbox Dark", "GruvboxDark", "Gruvbox Dark Hard"],
                 background: "#282828", surface: "#3C3836", text: "#EBDBB2", accent: "#FABD2F", accent2: "#FE8019",
                 swatches: ["#FB4934", "#FE8019", "#FABD2F", "#B8BB26", "#83A598", "#D3869B"],
                 bat: "gruvbox-dark", vscode: ["Gruvbox Dark Medium", "Gruvbox Dark Hard", "Gruvbox Material Dark"],
                 vscodeExtension: "jdinhlife.gruvbox", nvim: "gruvbox",
                 obsidian: ObsidianTheme(name: "Obsidian gruvbox", repo: "insanum/obsidian_gruvbox"),
                 mac: MacColors(accent: .orange, tint: "#FE8019"),
                 palette: Palette(base: "#282828", crust: "#1D2021", surface: "#3C3836", overlay: "#665C54", text: "#EBDBB2",
                                  red: "#FB4934", peach: "#FE8019", yellow: "#FABD2F", green: "#B8BB26", sapphire: "#8EC07C",
                                  blue: "#83A598", lavender: "#D3869B", mauve: "#D3869B")),
        ThemeDef(id: "everforest", name: "Everforest", ghostty: ["Everforest Dark Hard", "Everforest Dark - Hard", "Everforest Dark"],
                 background: "#2D353B", surface: "#3D484D", text: "#D3C6AA", accent: "#A7C080", accent2: "#83C092",
                 swatches: ["#E67E80", "#E69875", "#DBBC7F", "#A7C080", "#7FBBB3", "#D699B6"],
                 bat: "ansi", vscode: ["Everforest Dark"],
                 vscodeExtension: "sainnhe.everforest", nvim: "everforest",
                 obsidian: ObsidianTheme(name: "Everforest Enchanted", repo: "fireisgood/obsidian-everforest-enchanted"),
                 mac: MacColors(accent: .green, tint: "#A7C080"),
                 palette: Palette(base: "#272E33", crust: "#1E2326", surface: "#374145", overlay: "#7A8478", text: "#D3C6AA",
                                  red: "#E67E80", peach: "#E69875", yellow: "#DBBC7F", green: "#A7C080", sapphire: "#83C092",
                                  blue: "#7FBBB3", lavender: "#D699B6", mauve: "#D699B6")),
        ThemeDef(id: "nord", name: "Nord", ghostty: ["Nord"],
                 background: "#2E3440", surface: "#3B4252", text: "#ECEFF4", accent: "#88C0D0", accent2: "#81A1C1",
                 swatches: ["#BF616A", "#D08770", "#EBCB8B", "#A3BE8C", "#88C0D0", "#B48EAD"],
                 bat: "Nord", vscode: ["Nord"],
                 vscodeExtension: "arcticicestudio.nord-visual-studio-code", nvim: "nord",
                 obsidian: ObsidianTheme(name: "Obsidian Nord", repo: "insanum/obsidian_nord"),
                 mac: MacColors(accent: .blue, tint: "#88C0D0"),
                 palette: Palette(base: "#2E3440", crust: "#242933", surface: "#3B4252", overlay: "#4C566A", text: "#ECEFF4",
                                  red: "#BF616A", peach: "#D08770", yellow: "#EBCB8B", green: "#A3BE8C", sapphire: "#88C0D0",
                                  blue: "#81A1C1", lavender: "#B48EAD", mauve: "#B48EAD")),
        // Light theme: Rosé Pine Dawn everywhere (card, borders and apps).
        ThemeDef(id: "rose-pine", name: "Rosé Pine", ghostty: ["Rose Pine Dawn", "rose-pine-dawn", "Rosé Pine Dawn"],
                 background: "#FAF4ED", surface: "#F2E9E1", text: "#575279", accent: "#907AA9", accent2: "#D7827E",
                 swatches: ["#B4637A", "#EA9D34", "#D7827E", "#286983", "#56949F", "#907AA9"],
                 bat: "ansi", vscode: ["Rosé Pine Dawn", "Rose Pine Dawn"],
                 vscodeExtension: "mvllow.rose-pine", nvim: "rose-pine-dawn",
                 obsidian: ObsidianTheme(name: "Rose Pine", repo: "rose-pine/obsidian"),
                 mac: MacColors(accent: .pink, tint: "#D7827E"),
                 palette: Palette(base: "#FAF4ED", crust: "#FFFAF3", surface: "#F2E9E1", overlay: "#9893A5", text: "#575279",
                                  red: "#B4637A", peach: "#D7827E", yellow: "#EA9D34", green: "#286983", sapphire: "#56949F",
                                  blue: "#56949F", lavender: "#907AA9", mauve: "#907AA9"),
                 light: true),
        // Light theme: Kanagawa Lotus everywhere (card, borders and apps).
        ThemeDef(id: "kanagawa", name: "Kanagawa", ghostty: ["Kanagawa Lotus"],
                 background: "#F2ECBC", surface: "#E5DDB0", text: "#545464", accent: "#4D699B", accent2: "#624C83",
                 swatches: ["#C84053", "#CC6D00", "#77713F", "#6F894E", "#4D699B", "#624C83"],
                 bat: "ansi", vscode: ["Kanagawa Lotus"],
                 vscodeExtension: "metaphore.kanagawa-vscode-color-theme", nvim: "kanagawa-lotus",
                 obsidian: ObsidianTheme(name: "Kanagawa", repo: "sspaeti/obsidian_kanagawa"),
                 mac: MacColors(accent: .blue, tint: "#4D699B"),
                 palette: Palette(base: "#F2ECBC", crust: "#F2ECBC", surface: "#E5DDB0", overlay: "#8A8980", text: "#545464",
                                  red: "#C84053", peach: "#CC6D00", yellow: "#77713F", green: "#6F894E", sapphire: "#597B75",
                                  blue: "#4D699B", lavender: "#766B90", mauve: "#624C83"),
                 light: true),
        ThemeDef(id: "dracula", name: "Dracula", ghostty: ["Dracula", "Dracula+"],
                 background: "#282A36", surface: "#44475A", text: "#F8F8F2", accent: "#BD93F9", accent2: "#FF79C6",
                 swatches: ["#FF5555", "#FFB86C", "#F1FA8C", "#50FA7B", "#8BE9FD", "#BD93F9"],
                 bat: "Dracula", vscode: ["Dracula Theme", "Dracula"],
                 vscodeExtension: "dracula-theme.theme-dracula", nvim: "dracula",
                 obsidian: ObsidianTheme(name: "Dracula Official", repo: "dracula/obsidian"),
                 mac: MacColors(accent: .purple, tint: "#BD93F9"),
                 palette: Palette(base: "#282A36", crust: "#21222C", surface: "#44475A", overlay: "#6272A4", text: "#F8F8F2",
                                  red: "#FF5555", peach: "#FFB86C", yellow: "#F1FA8C", green: "#50FA7B", sapphire: "#8BE9FD",
                                  blue: "#BD93F9", lavender: "#BD93F9", mauve: "#FF79C6")),
        ThemeDef(id: "monolith", name: "Monolith", ghostty: ["Black Metal", "Builtin Dark"],
                 background: "#101010", surface: "#262626", text: "#E5E5E5", accent: "#E5E5E5", accent2: "#8A8A8A",
                 swatches: ["#FFFFFF", "#D4D4D4", "#A3A3A3", "#737373", "#525252", "#2E2E2E"],
                 bat: "ansi", vscode: [],
                 vscodeExtension: nil, nvim: "quiet", // Neovim's own black-and-white scheme
                 obsidian: ObsidianTheme(name: "Minimal", repo: "kepano/obsidian-minimal"),
                 mac: MacColors(accent: .graphite, tint: "#8A8A8A"),
                 palette: Palette(base: "#101010", crust: "#0A0A0A", surface: "#262626", overlay: "#525252", text: "#E5E5E5",
                                  red: "#E5E5E5", peach: "#D4D4D4", yellow: "#BDBDBD", green: "#A3A3A3", sapphire: "#8A8A8A",
                                  blue: "#8A8A8A", lavender: "#C4C4C4", mauve: "#E5E5E5")),
        // macOS: the Mac's own look. Light/dark on Auto, Multicolor accent, Default icons, automatic
        // highlight and folder colour, and macOS's own wallpapers (id = the picker's macOS tab).
        // Colours: Apple's system colours, as in Ghostty's "Apple System Colors" theme.
        ThemeDef(id: PickerModel.macScopeID, name: "macOS", ghostty: ["Apple System Colors"],
                 background: "#1E1E1E", surface: "#323232", text: "#FFFFFF", accent: "#0A84FF", accent2: "#BF5AF2",
                 swatches: ["#FF453A", "#FF9F0A", "#FFD60A", "#32D74B", "#0A84FF", "#BF5AF2"],
                 bat: "ansi", vscode: ["Default Dark Modern"],
                 vscodeExtension: nil, nvim: "default",
                 obsidian: nil,
                 mac: MacColors(accent: .blue, tint: "#0A84FF", system: true),
                 palette: Palette(base: "#1E1E1E", crust: "#1A1A1A", surface: "#323232", overlay: "#98989D", text: "#FFFFFF",
                                  red: "#FF453A", peach: "#FF9F0A", yellow: "#FFD60A", green: "#32D74B", sapphire: "#76D6FF",
                                  blue: "#0A84FF", lavender: "#5E5CE6", mauve: "#BF5AF2"),
                 auto: true),
    ]
}

/// macOS colours for a theme (System Settings › Appearance).
struct MacColors: Hashable {
    /// "Color": macOS only offers these, so it's the closest one. The numbers are what macOS saves.
    enum Accent: Int {
        case graphite = -1, red, orange, yellow, green, blue, purple, pink
    }
    let accent: Accent
    /// "Icon, widget & folder color": any colour works here, so it's the theme's own.
    /// The text highlight colour is mixed from it and the theme's background.
    /// Apps that take one accent colour (Zen, lazygit, eza) use it too.
    let tint: String
    /// Apple's defaults instead: Multicolor accent, automatic highlight, Default icon style and
    /// automatic folder colour (the macOS theme). `accent` and `tint` then only matter for the apps.
    var system = false
}

/// An Obsidian community theme: its name (also its folder name in <vault>/.obsidian/themes/) and the
/// GitHub repo its manifest.json and theme.css come from.
struct ObsidianTheme: Hashable {
    let name: String
    let repo: String
}

/// The colours Pyralis hands to terminal apps (Starship, fzf, btop). They're named after
/// Catppuccin's colours because your Starship prompt already uses those names.
/// Light themes use their light flavour here, so `crust` (the text on coloured prompt blocks) is light too.
struct Palette: Hashable {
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

/// "#RRGGBB" → red/green/blue between 0 and 1.
func rgbComponents(_ hex: String) -> (red: Double, green: Double, blue: Double) {
    let digits = hex.trimmingCharacters(in: CharacterSet(charactersIn: "#"))
    var value: UInt64 = 0
    Scanner(string: digits).scanHexInt64(&value)
    return (Double((value >> 16) & 0xFF) / 255, Double((value >> 8) & 0xFF) / 255, Double(value & 0xFF) / 255)
}

extension Color {
    init(hex: String) {
        let c = rgbComponents(hex)
        self.init(.sRGB, red: c.red, green: c.green, blue: c.blue, opacity: 1)
    }
}
