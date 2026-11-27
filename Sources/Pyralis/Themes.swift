// The themes Pyralis knows about. Each one matches a theme that ships with
// OmniShell (the bar), plus the colours used for borders and previews and
// the Ghostty theme name(s) to try.

import SwiftUI

struct ThemeDef: Identifiable, Hashable {
    let id: String          // OmniShell theme name (also used in config/state files)
    let name: String        // shown in the picker
    let ghostty: [String]   // Ghostty theme names to try, first one that exists wins
    let keywords: [String]  // folder/file names containing these count as this theme's wallpapers
    let background: String
    let surface: String
    let text: String
    let accent: String      // window border start colour
    let accent2: String     // window border end colour
    let swatches: [String]

    static func named(_ id: String) -> ThemeDef {
        all.first { $0.id == id } ?? all[0]
    }

    static let all: [ThemeDef] = [
        ThemeDef(id: "catppuccin", name: "Catppuccin", ghostty: ["Catppuccin Mocha"],
                 keywords: ["catppuccin", "catpuccin", "mocha"],
                 background: "#1E1E2E", surface: "#313244", text: "#CDD6F4", accent: "#CBA6F7", accent2: "#89B4FA",
                 swatches: ["#F38BA8", "#FAB387", "#F9E2AF", "#A6E3A1", "#89B4FA", "#CBA6F7"]),
        ThemeDef(id: "tokyo-night", name: "Tokyo Night", ghostty: ["TokyoNight", "Tokyo Night", "tokyonight"],
                 keywords: ["tokyo"],
                 background: "#1A1B26", surface: "#292E42", text: "#C0CAF5", accent: "#7AA2F7", accent2: "#BB9AF7",
                 swatches: ["#F7768E", "#FF9E64", "#E0AF68", "#9ECE6A", "#7AA2F7", "#BB9AF7"]),
        ThemeDef(id: "gruvbox", name: "Gruvbox", ghostty: ["Gruvbox Dark", "GruvboxDark", "Gruvbox Dark Hard"],
                 keywords: ["gruvbox"],
                 background: "#282828", surface: "#3C3836", text: "#EBDBB2", accent: "#FABD2F", accent2: "#FE8019",
                 swatches: ["#FB4934", "#FE8019", "#FABD2F", "#B8BB26", "#83A598", "#D3869B"]),
        ThemeDef(id: "everforest", name: "Everforest", ghostty: ["Everforest Dark Hard", "Everforest Dark - Hard", "Everforest Dark"],
                 keywords: ["everforest"],
                 background: "#2D353B", surface: "#3D484D", text: "#D3C6AA", accent: "#A7C080", accent2: "#83C092",
                 swatches: ["#E67E80", "#E69875", "#DBBC7F", "#A7C080", "#7FBBB3", "#D699B6"]),
        ThemeDef(id: "nord", name: "Nord", ghostty: ["Nord"],
                 keywords: ["nord"],
                 background: "#2E3440", surface: "#3B4252", text: "#ECEFF4", accent: "#88C0D0", accent2: "#81A1C1",
                 swatches: ["#BF616A", "#D08770", "#EBCB8B", "#A3BE8C", "#88C0D0", "#B48EAD"]),
        ThemeDef(id: "rose-pine", name: "Rosé Pine", ghostty: ["Rose Pine", "rose-pine", "Rosé Pine"],
                 keywords: ["rose-pine", "rose pine", "rosepine", "rosé"],
                 background: "#191724", surface: "#26233A", text: "#E0DEF4", accent: "#C4A7E7", accent2: "#EBBCBA",
                 swatches: ["#EB6F92", "#F6C177", "#EBBCBA", "#31748F", "#9CCFD8", "#C4A7E7"]),
        ThemeDef(id: "kanagawa", name: "Kanagawa", ghostty: ["Kanagawa Wave", "Kanagawa Dragon", "Kanagawa"],
                 keywords: ["kanagawa"],
                 background: "#1F1F28", surface: "#2A2A37", text: "#DCD7BA", accent: "#7E9CD8", accent2: "#957FB8",
                 swatches: ["#C34043", "#FFA066", "#E6C384", "#98BB6C", "#7E9CD8", "#957FB8"]),
        ThemeDef(id: "dracula", name: "Dracula", ghostty: ["Dracula", "Dracula+"],
                 keywords: ["dracula"],
                 background: "#282A36", surface: "#44475A", text: "#F8F8F2", accent: "#BD93F9", accent2: "#FF79C6",
                 swatches: ["#FF5555", "#FFB86C", "#F1FA8C", "#50FA7B", "#8BE9FD", "#BD93F9"]),
        ThemeDef(id: "monolith", name: "Monolith", ghostty: ["Black Metal", "Builtin Dark"],
                 keywords: ["monolith", "monochrome"],
                 background: "#101010", surface: "#262626", text: "#E5E5E5", accent: "#E5E5E5", accent2: "#8A8A8A",
                 swatches: ["#FFFFFF", "#D4D4D4", "#A3A3A3", "#737373", "#525252", "#2E2E2E"]),
    ]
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
