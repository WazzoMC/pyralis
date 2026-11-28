// Terminal apps that don't ship Pyralis's themes: Kitty, WezTerm and Alacritty. (Ghostty has its
// own themes and lives in Applier.swift.) Colours come from TerminalColors.swift.

import Foundation

extension Applier {
    // MARK: Kitty, WezTerm, Alacritty

    // These terminals don't ship Pyralis's themes, so Pyralis writes the colours itself
    // (TerminalColors.swift) into a file it owns, and the terminal's config loads that file. The line
    // that loads it is added once, at the end, so it wins over colours set earlier in the config.

    static func setKitty(_ theme: ThemeDef) {
        let folder = Paths.home.appendingPathComponent(".config/kitty", isDirectory: true)
        guard appInstalled("kitty") || FileManager.default.fileExists(atPath: folder.path) else { return }
        let c = TerminalColors.named(theme.id)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let colours = ["# Written by Pyralis when you switch theme (changes here get replaced).",
                       "background \(c.background)", "foreground \(c.foreground)",
                       "cursor \(c.cursor)", "cursor_text_color \(c.cursorText)",
                       "selection_background \(c.selectionBackground)", "selection_foreground \(c.selectionForeground)"]
            + c.palette.enumerated().map { "color\($0.offset) \($0.element)" }
        let themeChanged = writeIfChanged(colours.joined(separator: "\n") + "\n", to: folder.appendingPathComponent("pyralis-theme.conf"))
        let configChanged = addOnce(["# Pyralis: colours follow your theme", "include pyralis-theme.conf"],
                                    marker: "pyralis-theme.conf", to: folder.appendingPathComponent("kitty.conf"))
        guard themeChanged || configChanged else { return }
        // Kitty reloads its config when it receives SIGUSR1.
        let reload = Process()
        reload.executableURL = URL(fileURLWithPath: "/usr/bin/pkill")
        reload.arguments = ["-USR1", "-x", "kitty"]
        try? reload.run()
    }

    static func setAlacritty(_ theme: ThemeDef) {
        let folder = Paths.home.appendingPathComponent(".config/alacritty", isDirectory: true)
        guard appInstalled("Alacritty") || FileManager.default.fileExists(atPath: folder.path) else { return }
        let c = TerminalColors.named(theme.id)
        let names = ["black", "red", "green", "yellow", "blue", "magenta", "cyan", "white"]
        func section(_ title: String, _ offset: Int) -> [String] {
            ["", "[colors.\(title)]"] + names.enumerated().map { "\($0.element) = \"\(c.palette[$0.offset + offset])\"" }
        }
        let colours = ["# Written by Pyralis when you switch theme (changes here get replaced).",
                       "[colors.primary]", "background = \"\(c.background)\"", "foreground = \"\(c.foreground)\"",
                       "", "[colors.cursor]", "cursor = \"\(c.cursor)\"", "text = \"\(c.cursorText)\"",
                       "", "[colors.selection]", "background = \"\(c.selectionBackground)\"", "text = \"\(c.selectionForeground)\""]
            + section("normal", 0) + section("bright", 8)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        writeIfChanged(colours.joined(separator: "\n") + "\n", to: folder.appendingPathComponent("pyralis-theme.toml"))
        // Alacritty watches its config and the files it imports, so the colours change by themselves.
        let config = [folder.appendingPathComponent("alacritty.toml"), Paths.home.appendingPathComponent(".alacritty.toml")]
            .first { FileManager.default.fileExists(atPath: $0.path) } ?? folder.appendingPathComponent("alacritty.toml")
        let path = "\"~/.config/alacritty/pyralis-theme.toml\""
        guard FileManager.default.fileExists(atPath: config.path) else {
            writeIfChanged("[general]\nimport = [\(path)]\n", to: config)
            return
        }
        // TOML only allows [general] once, so add the import to the existing section if there is one.
        editLines(of: config) { lines in
            guard !lines.contains(where: { $0.contains("pyralis-theme.toml") }) else { return lines }
            var out = lines
            guard let general = out.firstIndex(where: { $0.trimmingCharacters(in: .whitespaces) == "[general]" }) else {
                while let last = out.last, last.trimmingCharacters(in: .whitespaces).isEmpty { out.removeLast() }
                return out + ["", "[general]", "import = [\(path)]", ""]
            }
            var index = general + 1
            while index < out.count, !out[index].trimmingCharacters(in: .whitespaces).hasPrefix("[") {
                let line = out[index].trimmingCharacters(in: .whitespaces)
                if isKey(line, "import"), let bracket = out[index].firstIndex(of: "[") {
                    // Imports load in order and later ones win, so ours goes last.
                    if let close = out[index].lastIndex(of: "]") {
                        let inside = out[index][out[index].index(after: bracket)..<close].trimmingCharacters(in: .whitespaces)
                        out[index] = "import = [" + (inside.isEmpty ? path : "\(inside), \(path)") + "]"
                    }
                    return out
                }
                index += 1
            }
            out.insert("import = [\(path)]", at: general + 1)
            return out
        }
    }

    static func setWezTerm(_ theme: ThemeDef) {
        let folder = Paths.home.appendingPathComponent(".config/wezterm", isDirectory: true)
        let homeConfig = Paths.home.appendingPathComponent(".wezterm.lua")
        guard appInstalled("WezTerm") || FileManager.default.fileExists(atPath: folder.path)
                || FileManager.default.fileExists(atPath: homeConfig.path) else { return }
        let c = TerminalColors.named(theme.id)
        func list(_ colours: ArraySlice<String>) -> String { colours.map { "\"\($0)\"" }.joined(separator: ", ") }
        let module = """
        -- Written by Pyralis when you switch theme (changes here get replaced).
        -- Your wezterm.lua runs this; WezTerm reloads by itself when it changes.
        local wezterm = require("wezterm")
        return function(config)
          wezterm.add_to_config_reload_watch_list(os.getenv("HOME") .. "/.config/wezterm/pyralis-theme.lua")
          config.color_scheme = nil -- a colour scheme would win over these colours
          config.colors = {
            background = "\(c.background)", foreground = "\(c.foreground)",
            cursor_bg = "\(c.cursor)", cursor_fg = "\(c.cursorText)", cursor_border = "\(c.cursor)",
            selection_bg = "\(c.selectionBackground)", selection_fg = "\(c.selectionForeground)",
            ansi = { \(list(c.palette[0..<8])) },
            brights = { \(list(c.palette[8..<16])) },
          }
        end

        """
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        writeIfChanged(module, to: folder.appendingPathComponent("pyralis-theme.lua"))
        let config = [homeConfig, folder.appendingPathComponent("wezterm.lua")]
            .first { FileManager.default.fileExists(atPath: $0.path) } ?? folder.appendingPathComponent("wezterm.lua")
        func loader(_ name: String) -> [String] {
            ["-- Pyralis: colours follow your theme",
             "local pyralis_ok, pyralis = pcall(dofile, os.getenv(\"HOME\") .. \"/.config/wezterm/pyralis-theme.lua\")",
             "if pyralis_ok then pyralis(\(name)) end"]
        }
        guard FileManager.default.fileExists(atPath: config.path) else {
            writeIfChanged((["local wezterm = require(\"wezterm\")", "local config = wezterm.config_builder()", ""]
                            + loader("config") + ["", "return config", ""]).joined(separator: "\n"), to: config)
            return
        }
        // Put the loader just before the config's last `return <name>` line.
        let changed = editLines(of: config) { lines in
            guard !lines.contains(where: { $0.contains("pyralis-theme.lua") }),
                  let index = lines.lastIndex(where: { $0.trimmingCharacters(in: .whitespaces).hasPrefix("return ") }) else { return lines }
            let name = lines[index].trimmingCharacters(in: .whitespaces).dropFirst("return ".count)
            guard !name.isEmpty, name.allSatisfy({ $0.isLetter || $0.isNumber || $0 == "_" }) else { return lines }
            var out = lines
            out.insert(contentsOf: loader(String(name)) + [""], at: index)
            return out
        }
        if !changed, let text = try? String(contentsOf: config, encoding: .utf8), !text.contains("pyralis-theme.lua") {
            NSLog("Pyralis: couldn't add the colours to \(config.path) (it doesn't end with `return config`), see the README")
        }
    }
}
