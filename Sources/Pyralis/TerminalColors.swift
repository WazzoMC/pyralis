// The 16 terminal colours (+ background, cursor, selection) for each theme, for terminals that
// don't come with themes of their own (Kitty, WezTerm, Alacritty). Generated once from the
// matching Ghostty themes (iTerm2-Color-Schemes, MIT licence); light themes use their light flavour.

struct TerminalColors {
    let background, foreground, cursor, cursorText, selectionBackground, selectionForeground: String
    let palette: [String] // ANSI colours 0–15

    static func named(_ themeID: String) -> TerminalColors { all[themeID] ?? all["catppuccin"]! }

    static let all: [String: TerminalColors] = [
        // Apple System Colors (the macOS theme, dark) and Apple System Colors Light (its light flavour)
        "macos": TerminalColors(background: "#1E1E1E", foreground: "#FFFFFF",
                                cursor: "#98989D", cursorText: "#FFFFFF",
                                selectionBackground: "#3F638B", selectionForeground: "#FFFFFF",
                                palette: ["#1A1A1A", "#CC372E", "#26A439", "#CDAC08", "#0869CB", "#9647BF", "#479EC2", "#98989D",
                                          "#464646", "#FF453A", "#32D74B", "#FFD60A", "#0A84FF", "#BF5AF2", "#76D6FF", "#FFFFFF"]),
        "macos-light": TerminalColors(background: "#FEFFFF", foreground: "#000000",
                                cursor: "#98989D", cursorText: "#FFFFFF",
                                selectionBackground: "#ABD8FF", selectionForeground: "#000000",
                                palette: ["#1A1A1A", "#CC372E", "#26A439", "#CDAC08", "#0869CB", "#9647BF", "#479EC2", "#98989D",
                                          "#464646", "#FF453A", "#32D74B", "#E5BC00", "#0A84FF", "#BF5AF2", "#69C9F2", "#FFFFFF"]),
        // Catppuccin Mocha
        "catppuccin": TerminalColors(background: "#1E1E2E", foreground: "#CDD6F4",
                                cursor: "#F5E0DC", cursorText: "#1E1E2E",
                                selectionBackground: "#F5E0DC", selectionForeground: "#1E1E2E",
                                palette: ["#45475A", "#F38BA8", "#A6E3A1", "#F9E2AF", "#89B4FA", "#F5C2E7", "#94E2D5", "#BAC2DE",
                                          "#585B70", "#F7AEC2", "#C2ECBF", "#FCD682", "#AECCFC", "#F398DA", "#B1EAE1", "#A6ADC8"]),
        // TokyoNight
        "tokyo-night": TerminalColors(background: "#1A1B26", foreground: "#C0CAF5",
                                cursor: "#C0CAF5", cursorText: "#15161E",
                                selectionBackground: "#33467C", selectionForeground: "#C0CAF5",
                                palette: ["#15161E", "#F7768E", "#9ECE6A", "#E0AF68", "#7AA2F7", "#BB9AF7", "#7DCFFF", "#A9B1D6",
                                          "#414868", "#F7768E", "#9ECE6A", "#E0AF68", "#7AA2F7", "#BB9AF7", "#7DCFFF", "#C0CAF5"]),
        // Gruvbox Dark
        "gruvbox": TerminalColors(background: "#282828", foreground: "#EBDBB2",
                                cursor: "#EBDBB2", cursorText: "#282828",
                                selectionBackground: "#665C54", selectionForeground: "#EBDBB2",
                                palette: ["#282828", "#CC241D", "#98971A", "#D79921", "#458588", "#B16286", "#689D6A", "#A89984",
                                          "#928374", "#FB4934", "#B8BB26", "#FABD2F", "#83A598", "#D3869B", "#8EC07C", "#EBDBB2"]),
        // Everforest Dark Hard
        "everforest": TerminalColors(background: "#1E2326", foreground: "#D3C6AA",
                                cursor: "#E69875", cursorText: "#4C3743",
                                selectionBackground: "#4C3743", selectionForeground: "#D3C6AA",
                                palette: ["#7A8478", "#E67E80", "#A7C080", "#DBBC7F", "#7FBBB3", "#D699B6", "#83C092", "#F2EFDF",
                                          "#A6B0A0", "#F85552", "#8DA101", "#DFA000", "#3A94C5", "#DF69BA", "#35A77C", "#FFFBEF"]),
        // Nord
        "nord": TerminalColors(background: "#2E3440", foreground: "#D8DEE9",
                                cursor: "#ECEFF4", cursorText: "#282828",
                                selectionBackground: "#ECEFF4", selectionForeground: "#4C566A",
                                palette: ["#3B4252", "#BF616A", "#A3BE8C", "#EBCB8B", "#81A1C1", "#B48EAD", "#88C0D0", "#E5E9F0",
                                          "#596377", "#BF616A", "#A3BE8C", "#EBCB8B", "#81A1C1", "#B48EAD", "#8FBCBB", "#ECEFF4"]),
        // Rose Pine Dawn
        "rose-pine": TerminalColors(background: "#FAF4ED", foreground: "#575279",
                                cursor: "#575279", cursorText: "#FAF4ED",
                                selectionBackground: "#DFDAD9", selectionForeground: "#575279",
                                palette: ["#F2E9E1", "#B4637A", "#286983", "#EA9D34", "#56949F", "#907AA9", "#D7827E", "#575279",
                                          "#9893A5", "#B4637A", "#286983", "#EA9D34", "#56949F", "#907AA9", "#D7827E", "#575279"]),
        // Kanagawa Lotus
        "kanagawa": TerminalColors(background: "#F2ECBC", foreground: "#545464",
                                cursor: "#43436C", cursorText: "#F2ECBC",
                                selectionBackground: "#545464", selectionForeground: "#F2ECBC",
                                palette: ["#1F1F28", "#C84053", "#6F894E", "#77713F", "#4D699B", "#B35B79", "#597B75", "#545464",
                                          "#8A8980", "#D7474B", "#6E915F", "#836F4A", "#6693BF", "#624C83", "#5E857A", "#43436C"]),
        // Dracula
        "dracula": TerminalColors(background: "#282A36", foreground: "#F8F8F2",
                                cursor: "#F8F8F2", cursorText: "#282A36",
                                selectionBackground: "#44475A", selectionForeground: "#FFFFFF",
                                palette: ["#21222C", "#FF5555", "#50FA7B", "#F1FA8C", "#BD93F9", "#FF79C6", "#8BE9FD", "#F8F8F2",
                                          "#6272A4", "#FF6E6E", "#69FF94", "#FFFFA5", "#D6ACFF", "#FF92DF", "#A4FFFF", "#FFFFFF"]),
        // Black Metal
        "monolith": TerminalColors(background: "#000000", foreground: "#C1C1C1",
                                cursor: "#C1C1C1", cursorText: "#8E8E8E",
                                selectionBackground: "#C1C1C1", selectionForeground: "#000000",
                                palette: ["#000000", "#486E6F", "#DD9999", "#A06666", "#888888", "#999999", "#AAAAAA", "#C1C1C1",
                                          "#404040", "#486E6F", "#DD9999", "#A06666", "#888888", "#999999", "#AAAAAA", "#C1C1C1"]),
    ]
}
