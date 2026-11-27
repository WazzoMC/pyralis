// Theming the terminal tools and code editors. Like everything in Applier, this only runs at the
// moment you apply a theme, and any app that isn't installed is skipped.
//   • Starship → a `[palettes.pyralis]` section + `palette = 'pyralis'` in ~/.config/starship.toml.
//                Starship reads that file at every prompt, so open tabs change at their next prompt.
//   • fzf      → ~/.config/pyralis/fzf-colors, which fzf reads each time it starts. Your shell config
//                needs `export FZF_DEFAULT_OPTS_FILE=~/.config/pyralis/fzf-colors` once.
//   • bat      → the `--theme=` line in ~/.config/bat/config (a BAT_THEME variable would win over it).
//   • btop     → ~/.config/btop/themes/pyralis.theme + `color_theme = "pyralis"`; a running btop reloads.
//   • VS Code  → "workbench.colorTheme" in settings.json (also VSCodium and Cursor), only themes you
//                have installed. VS Code notices the change by itself.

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

    // MARK: VS Code, VSCodium, Cursor

    /// Each editor's settings file and the folder its extensions are installed in.
    private static let editors: [(settings: String, extensions: String)] = [
        ("Library/Application Support/Code/User/settings.json", ".vscode/extensions"),
        ("Library/Application Support/VSCodium/User/settings.json", ".vscode-oss/extensions"),
        ("Library/Application Support/Cursor/User/settings.json", ".cursor/extensions"),
    ]

    static func setVSCode(_ theme: ThemeDef) {
        for editor in editors {
            let settings = Paths.home.appendingPathComponent(editor.settings)
            guard FileManager.default.fileExists(atPath: settings.path) else { continue }
            let installed = installedColorThemes(in: Paths.home.appendingPathComponent(editor.extensions))
            // A theme that isn't installed would just show VS Code's default, so pick the right default ourselves.
            let value = theme.vscode.lazy.compactMap { installed[$0] }.first
                ?? (theme.light ? "Default Light Modern" : "Default Dark Modern")
            // settings.json may contain comments, so edit the one line instead of rewriting it as JSON.
            editLines(of: settings) { lines in
                var out = lines
                let key = "\"workbench.colorTheme\""
                if let index = out.firstIndex(where: { $0.trimmingCharacters(in: .whitespaces).hasPrefix(key) }) {
                    let line = out[index]
                    let indent = line.prefix { $0 == " " || $0 == "\t" }
                    let comma = line.trimmingCharacters(in: .whitespaces).hasSuffix(",") ? "," : ""
                    out[index] = "\(indent)\(key): \"\(value)\"\(comma)"
                } else if let brace = out.firstIndex(where: { $0.trimmingCharacters(in: .whitespaces) == "{" }) {
                    out.insert("    \(key): \"\(value)\",", at: brace + 1)
                }
                return out
            }
        }
    }

    /// Theme name → the value VS Code expects in settings, for every colour theme in an extensions folder.
    private static func installedColorThemes(in folder: URL) -> [String: String] {
        var found: [String: String] = [:]
        let extensions = (try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)) ?? []
        for extensionFolder in extensions {
            guard let data = try? Data(contentsOf: extensionFolder.appendingPathComponent("package.json")),
                  let package = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any],
                  let contributes = package["contributes"] as? [String: Any],
                  let themes = contributes["themes"] as? [[String: Any]] else { continue }
            for theme in themes {
                guard let label = theme["label"] as? String else { continue }
                let value = (theme["id"] as? String) ?? label
                found[label] = value
                found[value] = value
            }
        }
        return found
    }

    // MARK: Helpers

    /// Writes a file Pyralis owns. Returns true if the content changed.
    @discardableResult
    private static func writeIfChanged(_ text: String, to url: URL) -> Bool {
        if (try? String(contentsOf: url, encoding: .utf8)) == text { return false }
        do {
            try text.write(to: url, atomically: true, encoding: .utf8)
            return true
        } catch {
            NSLog("Pyralis: could not write \(url.path): \(error)")
            return false
        }
    }

    private static func isInstalled(_ command: String) -> Bool {
        ["/opt/homebrew/bin", "/usr/local/bin", "/usr/bin"].contains {
            FileManager.default.isExecutableFile(atPath: "\($0)/\(command)")
        }
    }
}
