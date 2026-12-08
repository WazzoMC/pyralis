// Theming the tools that run inside the terminal. Each only runs at the moment you apply a theme,
// and any tool that isn't installed is skipped.
//   • Starship → a `[palettes.pyralis]` section + `palette = 'pyralis'` in ~/.config/starship.toml.
//                Starship reads that file at every prompt, so open tabs change at their next prompt.
//   • fzf      → ~/.config/pyralis/fzf-colors, which fzf reads each time it starts. Your shell config
//                needs `export FZF_DEFAULT_OPTS_FILE=~/.config/pyralis/fzf-colors` once.
//   • bat      → the `--theme=` line in ~/.config/bat/config (a BAT_THEME variable would win over it).
//   • btop     → ~/.config/btop/themes/pyralis.theme + `color_theme = "pyralis"`; a running btop reloads.
//   • eza      → ~/.config/eza/theme.yml, read every time eza runs.
//   • lazygit  → the `theme:` block under `gui:` in lazygit's config.yml, used on its next start.
//   • tmux     → ~/.config/tmux/pyralis-theme.conf, loaded from tmux.conf; a running tmux reloads.

import Foundation

extension Applier {
    // MARK: Starship

    static func setStarship(_ theme: ThemeDef) {
        let file = Paths.home.appendingPathComponent(".config/starship.toml")
        let block = ["[palettes.pyralis]", "# Written by Pyralis when you switch theme (changes here get replaced)."]
            + theme.palette.named.map { "\($0.name) = \"\($0.hex)\"" }
        editLines(of: file) { lines in
            var out = lines
            // Point Starship at our palette. `palette` is a top-level key, so it can go first if it's missing.
            if let index = out.firstIndex(where: { isKey($0.trimmingCharacters(in: .whitespaces), "palette") }) {
                out[index] = "palette = 'pyralis'"
            } else {
                out.insert("palette = 'pyralis'", at: 0)
            }
            // Replace our palette section, or add it at the end the first time.
            if let start = out.firstIndex(where: { $0.trimmingCharacters(in: .whitespaces) == "[palettes.pyralis]" }) {
                var end = start + 1
                while end < out.count, !out[end].trimmingCharacters(in: .whitespaces).hasPrefix("[") { end += 1 }
                while end > start + 1, out[end - 1].trimmingCharacters(in: .whitespaces).isEmpty { end -= 1 }
                out.replaceSubrange(start..<end, with: block)
            } else {
                while let last = out.last, last.trimmingCharacters(in: .whitespaces).isEmpty { out.removeLast() }
                out += [""] + block + [""]
            }
            return out
        }
    }

    // MARK: fzf

    static func setFzf(_ theme: ThemeDef) {
        guard isInstalled("fzf") || FileManager.default.fileExists(atPath: Paths.fzfColors.path) else { return }
        let p = theme.palette
        // bg:-1 keeps the terminal's own background (so Ghostty's transparency still shows).
        let options = """
        --color=bg+:\(p.surface),bg:-1,spinner:\(p.peach),hl:\(p.red)
        --color=fg:\(p.text),header:\(p.red),info:\(p.mauve),pointer:\(p.peach)
        --color=marker:\(p.lavender),fg+:\(p.text),prompt:\(p.mauve),hl+:\(p.red)
        --color=selected-bg:\(p.surface),border:\(p.overlay),label:\(p.text)

        """
        writeIfChanged(options, to: Paths.fzfColors)
    }

    // MARK: bat

    static func setBat(_ theme: ThemeDef) {
        let file = Paths.home.appendingPathComponent(".config/bat/config")
        let line = "--theme=\"\(theme.bat)\""
        if FileManager.default.fileExists(atPath: file.path) {
            editLines(of: file) { lines in
                var out = lines
                if let index = out.firstIndex(where: { $0.trimmingCharacters(in: .whitespaces).hasPrefix("--theme=") }) {
                    out[index] = line
                } else {
                    out.insert(line, at: 0)
                }
                return out
            }
        } else if isInstalled("bat") {
            try? FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
            writeIfChanged("# bat settings. Pyralis changes the --theme line when you switch theme.\n\(line)\n", to: file)
        }
    }

    // MARK: btop

    static func setBtop(_ theme: ThemeDef) {
        let folder = Paths.home.appendingPathComponent(".config/btop", isDirectory: true)
        let settings = folder.appendingPathComponent("btop.conf")
        guard FileManager.default.fileExists(atPath: settings.path) else { return }
        let themes = folder.appendingPathComponent("themes", isDirectory: true)
        try? FileManager.default.createDirectory(at: themes, withIntermediateDirectories: true)
        let themeChanged = writeIfChanged(btopTheme(theme.palette), to: themes.appendingPathComponent("pyralis.theme"))
        let settingsChanged = editLines(of: settings) { lines in
            var out = lines
            if let index = out.firstIndex(where: { isKey($0.trimmingCharacters(in: .whitespaces), "color_theme") }) {
                out[index] = "color_theme = \"pyralis\""
            }
            return out
        }
        guard themeChanged || settingsChanged else { return }
        // btop reloads its settings (and so the theme) when it receives SIGUSR2.
        let reload = Process()
        reload.executableURL = URL(fileURLWithPath: "/usr/bin/pkill")
        reload.arguments = ["-USR2", "-x", "btop"]
        try? reload.run()
    }

    private static func btopTheme(_ p: Palette) -> String {
        let colours: [(String, String)] = [
            ("main_bg", p.base), ("main_fg", p.text), ("title", p.text), ("hi_fg", p.blue),
            ("selected_bg", p.surface), ("selected_fg", p.blue), ("inactive_fg", p.overlay),
            ("graph_text", p.text), ("meter_bg", p.surface), ("proc_misc", p.lavender), ("div_line", p.overlay),
            ("cpu_box", p.mauve), ("mem_box", p.green), ("net_box", p.red), ("proc_box", p.blue),
            ("temp_start", p.green), ("temp_mid", p.yellow), ("temp_end", p.red),
            ("cpu_start", p.sapphire), ("cpu_mid", p.blue), ("cpu_end", p.lavender),
            ("free_start", p.mauve), ("free_mid", p.lavender), ("free_end", p.blue),
            ("cached_start", p.sapphire), ("cached_mid", p.blue), ("cached_end", p.lavender),
            ("available_start", p.peach), ("available_mid", p.yellow), ("available_end", p.red),
            ("used_start", p.green), ("used_mid", p.sapphire), ("used_end", p.blue),
            ("download_start", p.peach), ("download_mid", p.mauve), ("download_end", p.red),
            ("upload_start", p.green), ("upload_mid", p.sapphire), ("upload_end", p.blue),
            ("process_start", p.sapphire), ("process_mid", p.lavender), ("process_end", p.mauve),
        ]
        return "# Written by Pyralis when you switch theme (changes here get replaced).\n"
            + colours.map { "theme[\($0.0)]=\"\($0.1)\"" }.joined(separator: "\n") + "\n"
    }

    // MARK: eza, lazygit, tmux

    /// eza reads ~/.config/eza/theme.yml every time it runs, so `ls` changes straight away in every tab.
    /// The whole file is Pyralis's; one you made yourself is kept as theme.yml.pyralis-backup first.
    static func setEza(_ theme: ThemeDef) {
        guard isInstalled("eza") else { return }
        let p = theme.palette
        func fg(_ hex: String, _ extra: String = "") -> String { "{foreground: \"\(hex)\"\(extra)}" }
        let bold = ", is_bold: true", underline = ", is_underline: true"
        let lines = [
            "# Written by Pyralis when you switch theme (changes here get replaced).",
            "colourful: true",
            "filekinds:",
            "  normal: \(fg(p.text))", "  directory: \(fg(p.blue, bold))", "  symlink: \(fg(p.sapphire))",
            "  pipe: \(fg(p.overlay))", "  block_device: \(fg(p.red))", "  char_device: \(fg(p.red))",
            "  socket: \(fg(p.mauve))", "  special: \(fg(p.mauve))", "  executable: \(fg(p.green, bold))",
            "  mount_point: \(fg(p.sapphire, underline))",
            "perms:",
            "  user_read: \(fg(p.yellow))", "  user_write: \(fg(p.red))", "  user_execute_file: \(fg(p.green))",
            "  user_execute_other: \(fg(p.green))", "  group_read: \(fg(p.yellow))", "  group_write: \(fg(p.red))",
            "  group_execute: \(fg(p.green))", "  other_read: \(fg(p.yellow))", "  other_write: \(fg(p.red))",
            "  other_execute: \(fg(p.green))", "  special_user_file: \(fg(p.mauve))", "  special_other: \(fg(p.overlay))",
            "  attribute: \(fg(p.overlay))",
            "size:",
            "  major: \(fg(p.overlay))", "  minor: \(fg(p.sapphire))",
            "  number_byte: \(fg(p.text))", "  number_kilo: \(fg(p.text))", "  number_mega: \(fg(p.sapphire))",
            "  number_giga: \(fg(p.mauve))", "  number_huge: \(fg(p.red))",
            "  unit_byte: \(fg(p.overlay))", "  unit_kilo: \(fg(p.sapphire))", "  unit_mega: \(fg(p.mauve))",
            "  unit_giga: \(fg(p.mauve))", "  unit_huge: \(fg(p.red))",
            "users:",
            "  user_you: \(fg(p.peach))", "  user_root: \(fg(p.red))", "  user_other: \(fg(p.mauve))",
            "  group_yours: \(fg(p.peach))", "  group_other: \(fg(p.overlay))", "  group_root: \(fg(p.red))",
            "links:",
            "  normal: \(fg(p.sapphire))", "  multi_link_file: \(fg(p.peach))",
            "git:",
            "  new: \(fg(p.green))", "  modified: \(fg(p.yellow))", "  deleted: \(fg(p.red))",
            "  renamed: \(fg(p.sapphire))", "  typechange: \(fg(p.mauve))", "  ignored: \(fg(p.overlay))",
            "  conflicted: \(fg(p.red))",
            "git_repo:",
            "  branch_main: \(fg(p.text))", "  branch_other: \(fg(p.mauve))",
            "  git_clean: \(fg(p.green))", "  git_dirty: \(fg(p.red))",
            "punctuation: \(fg(p.overlay))", "date: \(fg(p.lavender))", "inode: \(fg(p.overlay))",
            "blocks: \(fg(p.overlay))", "header: \(fg(p.text, underline))", "octal: \(fg(p.sapphire))",
            "symlink_path: \(fg(p.sapphire))", "control_char: \(fg(p.red))", "broken_symlink: \(fg(p.red))",
            "broken_path_overlay: \(fg(p.overlay))",
        ]
        let folder = Paths.home.appendingPathComponent(".config/eza", isDirectory: true)
        let file = folder.appendingPathComponent("theme.yml")
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        if let existing = try? String(contentsOf: file, encoding: .utf8), !existing.hasPrefix("# Written by Pyralis") {
            let backup = URL(fileURLWithPath: file.path + ".pyralis-backup")
            if !FileManager.default.fileExists(atPath: backup.path) { try? existing.write(to: backup, atomically: true, encoding: .utf8) }
        }
        writeIfChanged(lines.joined(separator: "\n") + "\n", to: file)
    }

    /// lazygit's colours live in the `theme:` block under `gui:` in its config.yml. Pyralis replaces only
    /// that block (adding it the first time) and leaves the rest of the file alone. Lazygit uses it the
    /// next time it starts.
    static func setLazygit(_ theme: ThemeDef) {
        guard isInstalled("lazygit") else { return }
        let p = theme.palette, accent = theme.mac.tint
        func themeBlock(_ indent: String) -> [String] {
            let inner = indent + indent
            return ["\(indent)# Pyralis: colours follow your theme (this theme block gets replaced)",
                    "\(indent)theme:",
                    "\(inner)activeBorderColor: [\"\(accent)\", bold]",
                    "\(inner)inactiveBorderColor: [\"\(p.overlay)\"]",
                    "\(inner)searchingActiveBorderColor: [\"\(p.yellow)\", bold]",
                    "\(inner)optionsTextColor: [\"\(p.blue)\"]",
                    "\(inner)selectedLineBgColor: [\"\(p.surface)\"]",
                    "\(inner)inactiveViewSelectedLineBgColor: [\"\(p.surface)\"]",
                    "\(inner)cherryPickedCommitFgColor: [\"\(p.blue)\"]",
                    "\(inner)cherryPickedCommitBgColor: [\"\(p.surface)\"]",
                    "\(inner)markedBaseCommitFgColor: [\"\(p.blue)\"]",
                    "\(inner)markedBaseCommitBgColor: [\"\(p.yellow)\"]",
                    "\(inner)unstagedChangesColor: [\"\(p.red)\"]",
                    "\(inner)defaultFgColor: [\"\(p.text)\"]"]
        }
        let file = Paths.home.appendingPathComponent("Library/Application Support/lazygit/config.yml")
        guard FileManager.default.fileExists(atPath: file.path) else {
            try? FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
            writeIfChanged((["gui:"] + themeBlock("  ")).joined(separator: "\n") + "\n", to: file)
            return
        }
        func indent(of line: String) -> Int { line.prefix { $0 == " " }.count }
        func isContent(_ line: String) -> Bool {
            let t = line.trimmingCharacters(in: .whitespaces)
            return !t.isEmpty && !t.hasPrefix("#")
        }
        editLines(of: file) { lines in
            var out = lines
            guard let gui = out.firstIndex(where: { $0.hasPrefix("gui:") }) else {
                while let last = out.last, last.trimmingCharacters(in: .whitespaces).isEmpty { out.removeLast() }
                return out + ["", "gui:"] + themeBlock("  ") + [""]
            }
            // `gui: {...}` written on one line: leave it alone rather than risk breaking the file.
            guard out[gui].split(separator: "#", maxSplits: 1, omittingEmptySubsequences: false)[0]
                    .trimmingCharacters(in: .whitespaces) == "gui:" else {
                logOnce("lazygit's config has `gui:` on one line, not changing it")
                return lines
            }
            // The gui block ends at the next line that isn't indented.
            var end = gui + 1
            while end < out.count, !(isContent(out[end]) && indent(of: out[end]) == 0) { end += 1 }
            let step = (gui + 1 ..< end).first { isContent(out[$0]) }.map { indent(of: out[$0]) } ?? 2
            let pad = String(repeating: " ", count: max(step, 1))
            if let start = (gui + 1 ..< end).first(where: {
                indent(of: out[$0]) == step && out[$0].trimmingCharacters(in: .whitespaces).hasPrefix("theme:")
            }) {
                var stop = start + 1
                while stop < end, !(isContent(out[stop]) && indent(of: out[stop]) <= step) { stop += 1 }
                while stop > start + 1, !isContent(out[stop - 1]) { stop -= 1 } // keep blank lines and comments after it
                // Include our own comment line above it, if it's there.
                let from = start > gui + 1 && out[start - 1].contains("Pyralis") ? start - 1 : start
                out.replaceSubrange(from ..< stop, with: themeBlock(pad))
            } else {
                out.insert(contentsOf: themeBlock(pad), at: gui + 1)
            }
            return out
        }
    }

    /// tmux: a colours file Pyralis owns, loaded once from your tmux.conf with `source-file`.
    /// A running tmux loads it straight away.
    static func setTmux(_ theme: ThemeDef) {
        guard let tmux = commandPath("tmux") else { return }
        let p = theme.palette, accent = theme.mac.tint
        let colours = [
            "# Written by Pyralis when you switch theme (changes here get replaced).",
            "set -g status-style \"bg=\(p.base),fg=\(p.text)\"",
            "set -g window-status-style \"fg=\(p.overlay)\"",
            "set -g window-status-current-style \"bg=\(accent),fg=\(p.crust),bold\"",
            "set -g pane-border-style \"fg=\(p.surface)\"",
            "set -g pane-active-border-style \"fg=\(accent)\"",
            "set -g message-style \"bg=\(p.surface),fg=\(p.text)\"",
            "set -g message-command-style \"bg=\(p.surface),fg=\(p.text)\"",
            "set -g mode-style \"bg=\(p.surface),fg=\(p.text)\"",
            "set -g clock-mode-colour \"\(accent)\"",
            "set -g display-panes-active-colour \"\(accent)\"",
            "set -g display-panes-colour \"\(p.overlay)\"",
        ]
        let folder = Paths.home.appendingPathComponent(".config/tmux", isDirectory: true)
        let themeFile = folder.appendingPathComponent("pyralis-theme.conf")
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let themeChanged = writeIfChanged(colours.joined(separator: "\n") + "\n", to: themeFile)
        let config = [Paths.home.appendingPathComponent(".tmux.conf"), folder.appendingPathComponent("tmux.conf")]
            .first { FileManager.default.fileExists(atPath: $0.path) } ?? folder.appendingPathComponent("tmux.conf")
        // A tmux theme plugin (Catppuccin, Dracula, Nord, …) sets the same colours, and the two would fight
        // over the status bar. If there is one (and Pyralis isn't set up yet), leave tmux alone.
        if let text = try? String(contentsOf: config, encoding: .utf8), !text.contains("pyralis-theme.conf"),
           let plugin = tmuxThemePlugin(in: text) {
            logOnce("tmux already uses the \(plugin) theme plugin, leaving tmux's colours to it")
            return
        }
        addOnce(["# Pyralis: colours follow your theme", "source-file ~/.config/tmux/pyralis-theme.conf"],
                marker: "pyralis-theme.conf", to: config)
        guard themeChanged else { return }
        // Ask a running tmux to load the new colours (does nothing if tmux isn't running).
        let reload = Process()
        reload.executableURL = tmux
        reload.arguments = ["source-file", themeFile.path]
        reload.standardOutput = FileHandle.nullDevice
        reload.standardError = FileHandle.nullDevice
        try? reload.run()
    }

    /// The first theme plugin a tmux.conf loads (`set -g @plugin 'catppuccin/tmux'` and the like), if any.
    private static func tmuxThemePlugin(in config: String) -> String? {
        let themeWords = ["theme", "catppuccin", "dracula", "nord", "gruvbox", "tokyo", "rose-pine", "kanagawa",
                          "everforest", "flexoki", "monokai", "onedark", "solarized", "minimal-tmux-status", "powerline"]
        for line in config.components(separatedBy: "\n") {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            guard !trimmed.hasPrefix("#"), trimmed.contains("@plugin") else { continue }
            let lower = trimmed.lowercased()
            if let word = themeWords.first(where: lower.contains) {
                // Show the plugin's name, e.g. catppuccin/tmux.
                let name = trimmed.split(whereSeparator: { $0 == "'" || $0 == "\"" }).dropFirst().first.map(String.init)
                return name ?? word
            }
        }
        return nil
    }
}
