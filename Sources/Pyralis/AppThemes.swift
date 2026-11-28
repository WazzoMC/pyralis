// Theming the terminal tools and code editors. Like everything in Applier, this only runs at the
// moment you apply a theme, and any app that isn't installed is skipped.
//   • Starship → a `[palettes.pyralis]` section + `palette = 'pyralis'` in ~/.config/starship.toml.
//                Starship reads that file at every prompt, so open tabs change at their next prompt.
//   • fzf      → ~/.config/pyralis/fzf-colors, which fzf reads each time it starts. Your shell config
//                needs `export FZF_DEFAULT_OPTS_FILE=~/.config/pyralis/fzf-colors` once.
//   • bat      → the `--theme=` line in ~/.config/bat/config (a BAT_THEME variable would win over it).
//   • btop     → ~/.config/btop/themes/pyralis.theme + `color_theme = "pyralis"`; a running btop reloads.
//   • VS Code  → "workbench.colorTheme" in settings.json (also VSCodium and Cursor). A theme whose
//                extension is missing gets installed with the editor's own `code`/`codium` tool the first
//                time you pick it. VS Code notices the change by itself.
//   • Neovim   → ~/.config/nvim/lua/plugins/pyralis.lua (theme plugins for LazyVim) and
//                ~/.config/nvim/pyralis-theme.lua (the current theme); running Neovims reload it.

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

    private struct Editor {
        let name: String
        let settings: String    // settings.json, relative to your home folder
        let extensions: String  // where its extensions are installed, relative to your home folder
        let cli: [String]       // its command-line tool, used to install a missing theme
    }

    private static let editors = [
        Editor(name: "VS Code", settings: "Library/Application Support/Code/User/settings.json",
               extensions: ".vscode/extensions",
               cli: ["/Applications/Visual Studio Code.app/Contents/Resources/app/bin/code",
                     "~/Applications/Visual Studio Code.app/Contents/Resources/app/bin/code",
                     "/opt/homebrew/bin/code", "/usr/local/bin/code"]),
        Editor(name: "VSCodium", settings: "Library/Application Support/VSCodium/User/settings.json",
               extensions: ".vscode-oss/extensions",
               cli: ["/Applications/VSCodium.app/Contents/Resources/app/bin/codium",
                     "~/Applications/VSCodium.app/Contents/Resources/app/bin/codium",
                     "/opt/homebrew/bin/codium", "/usr/local/bin/codium"]),
        Editor(name: "Cursor", settings: "Library/Application Support/Cursor/User/settings.json",
               extensions: ".cursor/extensions",
               cli: ["/Applications/Cursor.app/Contents/Resources/app/bin/cursor",
                     "~/Applications/Cursor.app/Contents/Resources/app/bin/cursor"]),
    ]

    /// The theme most recently applied, so a slow extension install can't switch back to an older theme.
    private static var latestVSCodeTheme = ""
    /// Extension installs that are running right now ("editor/extension"), so they aren't started twice.
    private static var installing: Set<String> = []

    static func setVSCode(_ theme: ThemeDef) {
        latestVSCodeTheme = theme.id
        for editor in editors {
            let settings = Paths.home.appendingPathComponent(editor.settings)
            // Skip editors you don't have.
            guard cli(of: editor) != nil || FileManager.default.fileExists(atPath: settings.path) else { continue }
            if let value = installedTheme(theme, in: editor) {
                setColorTheme(value, in: settings)
                continue
            }
            // Not installed yet (normally the first-start install already did it): use VS Code's own
            // light or dark theme for now so it already matches, then install it and switch once that's done.
            setColorTheme(theme.light ? "Default Light Modern" : "Default Dark Modern", in: settings)
            if let id = theme.vscodeExtension { install([id], in: editor) { _ in } }
        }
    }

    /// Runs when Pyralis starts. Every editor you have that hasn't been set up yet gets all the themes
    /// installed in one go, in the background, so switching is instant from the first try. It's
    /// remembered per editor: one you install later gets the same the next time Pyralis starts (and
    /// its themes are installed on demand until then). If it fails (offline), it's tried again next start.
    /// Neovim: if you have a LazyVim setup, Pyralis's plugin file is added (or updated) now, so lazy.nvim
    /// downloads the theme plugins the next time Neovim starts. Your colour scheme only changes once
    /// you pick a theme. (Costs one small file read per start when nothing changed.)
    static func prepareEditorThemes(store: Store) {
        if store.config.applyNeovim { writeNeovimPlugins() }
        prepareObsidian(store: store)
        guard store.config.applyVSCode else { return }
        for editor in editors where !store.state.editorThemes.contains(editor.name) && cli(of: editor) != nil {
            let missing = ThemeDef.all.filter { installedTheme($0, in: editor) == nil }.compactMap(\.vscodeExtension)
            install(missing, in: editor) { succeeded in
                guard succeeded else { return }
                store.state.editorThemes.append(editor.name)
                store.saveState()
            }
        }
    }

    /// The first command-line tool of this editor that exists, or nil if the editor isn't installed.
    private static func cli(of editor: Editor) -> URL? {
        editor.cli.map(Paths.expand).first { FileManager.default.isExecutableFile(atPath: $0.path) }
    }

    /// Installs extensions with the editor's own tool (one process for all of them, works even when the
    /// editor is closed). Calls `done` on the main thread with whether it worked. Extensions that are
    /// already being installed are left out, so nothing is downloaded twice.
    private static func install(_ ids: [String], in editor: Editor, done: @escaping (Bool) -> Void) {
        let todo = ids.filter { installing.insert("\(editor.name)/\($0)").inserted }
        guard !todo.isEmpty else {
            done(ids.isEmpty) // nothing missing counts as done; already running elsewhere doesn't
            return
        }
        guard let cli = cli(of: editor) else {
            todo.forEach { installing.remove("\(editor.name)/\($0)") }
            done(false)
            return
        }
        NSLog("Pyralis: installing \(todo.joined(separator: ", ")) in \(editor.name)")
        let process = Process()
        process.executableURL = cli
        process.arguments = todo.flatMap { ["--install-extension", $0] }
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice
        process.terminationHandler = { finished in
            let succeeded = finished.terminationStatus == 0
            DispatchQueue.main.async {
                MainActor.assumeIsolated {
                    todo.forEach { installing.remove("\(editor.name)/\($0)") }
                    if !succeeded {
                        NSLog("Pyralis: couldn't install every theme in \(editor.name) (offline?), will try again later")
                    }
                    // If the theme you picked was waiting for this, switch to it now. Uses the latest
                    // pick, so a slow install can't switch you back to an older theme.
                    let current = ThemeDef.named(latestVSCodeTheme)
                    if !latestVSCodeTheme.isEmpty, let value = installedTheme(current, in: editor) {
                        setColorTheme(value, in: Paths.home.appendingPathComponent(editor.settings))
                    }
                    done(succeeded)
                }
            }
        }
        do {
            try process.run()
        } catch {
            todo.forEach { installing.remove("\(editor.name)/\($0)") }
            NSLog("Pyralis: couldn't start \(cli.path): \(error)")
            done(false)
        }
    }

    /// The settings value for this theme if one of its VS Code themes is installed in that editor.
    private static func installedTheme(_ theme: ThemeDef, in editor: Editor) -> String? {
        let installed = installedColorThemes(in: Paths.home.appendingPathComponent(editor.extensions))
        return theme.vscode.lazy.compactMap { installed[$0] }.first
    }

    /// settings.json may contain comments, so edit the one line instead of rewriting it as JSON.
    /// VS Code notices the change and switches by itself.
    private static func setColorTheme(_ value: String, in settings: URL) {
        // An editor that's installed but has never saved a setting has no settings.json yet.
        if !FileManager.default.fileExists(atPath: settings.path) {
            try? FileManager.default.createDirectory(at: settings.deletingLastPathComponent(), withIntermediateDirectories: true)
            writeIfChanged("{\n    \"workbench.colorTheme\": \"\(value)\"\n}\n", to: settings)
            return
        }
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

    // MARK: Neovim (LazyVim)

    /// The theme plugins Pyralis adds to LazyVim. LazyVim already comes with Tokyo Night and Catppuccin,
    /// and "quiet" (Monolith) is built into Neovim. They only load when used, so Neovim doesn't get slower.
    private static let neovimSpec = """
    -- Written by Pyralis (changes here get replaced).
    -- Adds the theme plugins Pyralis needs (they only load when they're used). Once you've picked a
    -- theme in Pyralis, LazyVim uses it: it lives in ~/.config/nvim/pyralis-theme.lua. Until then,
    -- your own colour scheme is left alone.
    return {
      { "ellisonleao/gruvbox.nvim", lazy = true },
      { "sainnhe/everforest", lazy = true },
      { "gbprod/nord.nvim", lazy = true },
      { "rose-pine/neovim", name = "rose-pine", lazy = true },
      { "rebelot/kanagawa.nvim", lazy = true },
      { "Mofiqul/dracula.nvim", lazy = true },
      {
        "LazyVim/LazyVim",
        opts = function(_, opts)
          local file = vim.fn.stdpath("config") .. "/pyralis-theme.lua"
          if vim.uv.fs_stat(file) then
            opts.colorscheme = function()
              dofile(file)
            end
          end
        end,
      },
    }

    """

    private static let neovimConfig = Paths.home.appendingPathComponent(".config/nvim", isDirectory: true)

    /// Adds (or updates) Pyralis's plugin file. Returns false if there's no LazyVim-style setup:
    /// lua/plugins/ is where LazyVim (and other lazy.nvim setups) look for plugin files.
    @discardableResult
    private static func writeNeovimPlugins() -> Bool {
        let plugins = neovimConfig.appendingPathComponent("lua/plugins", isDirectory: true)
        var isFolder: ObjCBool = false
        guard FileManager.default.fileExists(atPath: plugins.path, isDirectory: &isFolder), isFolder.boolValue else { return false }
        writeIfChanged(neovimSpec, to: plugins.appendingPathComponent("pyralis.lua"))
        return true
    }

    static func setNeovim(_ theme: ThemeDef) {
        let config = neovimConfig
        guard writeNeovimPlugins() else { return }
        let themeFile = """
        -- Written by Pyralis when you switch theme (changes here get replaced).
        vim.g.everforest_background = "hard"
        vim.o.background = "\(theme.light ? "light" : "dark")"
        pcall(vim.cmd.colorscheme, "\(theme.nvim)")

        """
        guard writeIfChanged(themeFile, to: config.appendingPathComponent("pyralis-theme.lua")),
              let nvim = ["/opt/homebrew/bin/nvim", "/usr/local/bin/nvim"].first(where: FileManager.default.isExecutableFile)
        else { return }
        // Every running Neovim listens on a socket in $TMPDIR/nvim.<user>/. Ask each one to load the new theme.
        // (A Neovim that was opened before Pyralis first added its theme plugins needs a restart once.)
        let sockets = Paths.expand(NSTemporaryDirectory()).appendingPathComponent("nvim.\(NSUserName())", isDirectory: true)
        let folders = (try? FileManager.default.contentsOfDirectory(at: sockets, includingPropertiesForKeys: nil)) ?? []
        for folder in folders {
            let files = (try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)) ?? []
            for socket in files where socket.lastPathComponent.hasPrefix("nvim.") {
                let reload = Process()
                reload.executableURL = URL(fileURLWithPath: nvim)
                reload.arguments = ["--server", socket.path, "--remote-expr",
                                    "luaeval('dofile(vim.fn.stdpath(\"config\") .. \"/pyralis-theme.lua\")')"]
                reload.standardOutput = FileHandle.nullDevice
                reload.standardError = FileHandle.nullDevice
                try? reload.run()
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

    // MARK: Kitty, WezTerm, Alacritty

    // These terminals don't ship Pyralis's themes, so Pyralis writes the colours itself
    // (TerminalColors.swift) into a file it owns, and the terminal's config loads that file. The line
    // that loads it is added once, at the end, so it wins over colours set earlier in the config.

    private static func appInstalled(_ name: String) -> Bool {
        ["/Applications/\(name).app", "~/Applications/\(name).app"]
            .contains { FileManager.default.fileExists(atPath: Paths.expand($0).path) }
    }

    /// Adds `block` at the end of a config file (or creates the file with it) unless `marker` is already in it.
    @discardableResult
    private static func addOnce(_ block: [String], marker: String, to file: URL, newFile: [String]? = nil) -> Bool {
        guard FileManager.default.fileExists(atPath: file.path) else {
            try? FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
            return writeIfChanged((newFile ?? block).joined(separator: "\n") + "\n", to: file)
        }
        return editLines(of: file) { lines in
            guard !lines.contains(where: { $0.contains(marker) }) else { return lines }
            var out = lines
            while let last = out.last, last.trimmingCharacters(in: .whitespaces).isEmpty { out.removeLast() }
            return out + [""] + block + [""]
        }
    }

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
                NSLog("Pyralis: lazygit's config has `gui:` on one line, not changing it")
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
        guard let tmux = ["/opt/homebrew/bin/tmux", "/usr/local/bin/tmux"].first(where: FileManager.default.isExecutableFile) else { return }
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
            NSLog("Pyralis: tmux already uses the \(plugin) theme plugin, leaving tmux's colours to it")
            return
        }
        addOnce(["# Pyralis: colours follow your theme", "source-file ~/.config/tmux/pyralis-theme.conf"],
                marker: "pyralis-theme.conf", to: config)
        guard themeChanged else { return }
        // Ask a running tmux to load the new colours (does nothing if tmux isn't running).
        let reload = Process()
        reload.executableURL = URL(fileURLWithPath: tmux)
        reload.arguments = ["source-file", themeFile.path]
        reload.standardOutput = FileHandle.nullDevice
        reload.standardError = FileHandle.nullDevice
        try? reload.run()
    }

    /// The first theme plugin a tmux.conf loads (`set -g @plugin 'catppuccin/tmux'` and the like), if any.
    private static func tmuxThemePlugin(in config: String) -> String? {
        let themeWords = ["theme", "catppuccin", "dracula", "nord", "gruvbox", "tokyo", "rose-pine", "kanagawa",
                          "everforest", "onedark", "solarized", "minimal-tmux-status", "powerline"]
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

    // MARK: Obsidian

    // Obsidian keeps everything per vault: themes in <vault>/.obsidian/themes/<name>/ (manifest.json +
    // theme.css) and the chosen one in <vault>/.obsidian/appearance.json ("cssTheme"). The list of
    // vaults is in Obsidian's own obsidian.json. Pyralis only adds theme folders that are missing
    // (never replaces or deletes one) and changes the theme settings, never your notes.

    private static let obsidianApps = ["/Applications/Obsidian.app", "~/Applications/Obsidian.app"]
    private static let obsidianVaultList = Paths.home
        .appendingPathComponent("Library/Application Support/obsidian/obsidian.json")
    /// The theme most recently applied, so a slow download can't switch back to an older theme.
    private static var latestObsidianTheme = ""
    /// Theme downloads running right now (by name), so nothing is downloaded twice at once.
    private static var obsidianDownloads: Set<String> = []

    /// The .obsidian folder of every vault Obsidian knows about (empty if Obsidian isn't installed).
    private static func obsidianVaults() -> [URL] {
        guard obsidianApps.contains(where: { FileManager.default.fileExists(atPath: Paths.expand($0).path) }),
              let data = try? Data(contentsOf: obsidianVaultList),
              let list = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any],
              let vaults = list["vaults"] as? [String: [String: Any]] else { return [] }
        return vaults.values.compactMap { $0["path"] as? String }
            .map { URL(fileURLWithPath: $0).appendingPathComponent(".obsidian", isDirectory: true) }
            .filter { FileManager.default.fileExists(atPath: $0.path) }
    }

    private static func themeFolder(_ theme: ObsidianTheme, in vault: URL) -> URL {
        vault.appendingPathComponent("themes/\(theme.name)", isDirectory: true)
    }

    private static func isInstalled(_ theme: ObsidianTheme, in vault: URL) -> Bool {
        FileManager.default.fileExists(atPath: themeFolder(theme, in: vault).appendingPathComponent("theme.css").path)
    }

    static func setObsidian(_ theme: ThemeDef, config: PyralisConfig) {
        latestObsidianTheme = theme.id
        for vault in obsidianVaults() {
            if isInstalled(theme.obsidian, in: vault) {
                setObsidianAppearance(theme, in: vault, config: config)
            } else {
                // Normally the first-start install already added it; if not, get it now and switch after.
                Task {
                    guard await installObsidianTheme(theme.obsidian, into: [vault]),
                          latestObsidianTheme == theme.id else { return }
                    setObsidianAppearance(theme, in: vault, config: config)
                }
            }
        }
    }

    /// Runs when Pyralis starts: every vault that hasn't been set up yet gets all the themes, once,
    /// in the background (remembered per vault in state.json, tried again next start if it failed).
    static func prepareObsidian(store: Store) {
        guard store.config.applyObsidian else { return }
        let vaults = obsidianVaults().filter { !store.state.editorThemes.contains("Obsidian \($0.path)") }
        guard !vaults.isEmpty else { return }
        Task {
            var failed: Set<String> = []
            for theme in Set(ThemeDef.all.map(\.obsidian)) {
                let missing = vaults.filter { !isInstalled(theme, in: $0) }
                if !missing.isEmpty, !(await installObsidianTheme(theme, into: missing)) {
                    missing.forEach { failed.insert($0.path) }
                }
            }
            for vault in vaults where !failed.contains(vault.path) {
                store.state.editorThemes.append("Obsidian \(vault.path)")
            }
            store.saveState()
        }
    }

    /// Downloads a theme's manifest.json and theme.css from GitHub (the same files Obsidian's own
    /// theme browser installs) and puts them into each vault that doesn't have it yet.
    private static func installObsidianTheme(_ theme: ObsidianTheme, into vaults: [URL]) async -> Bool {
        guard obsidianDownloads.insert(theme.name).inserted else { return false }
        defer { obsidianDownloads.remove(theme.name) }
        NSLog("Pyralis: downloading the \(theme.name) Obsidian theme")
        var files: [String: Data] = [:]
        for file in ["manifest.json", "theme.css"] {
            guard let url = URL(string: "https://raw.githubusercontent.com/\(theme.repo)/HEAD/\(file)"),
                  let (data, response) = try? await URLSession.shared.data(from: url),
                  (response as? HTTPURLResponse)?.statusCode == 200, !data.isEmpty else {
                NSLog("Pyralis: couldn't download the \(theme.name) Obsidian theme (offline?)")
                return false
            }
            files[file] = data
        }
        for vault in vaults where !isInstalled(theme, in: vault) {
            let folder = themeFolder(theme, in: vault)
            try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            for (name, data) in files {
                try? data.write(to: folder.appendingPathComponent(name), options: .atomic)
            }
        }
        return true
    }

    /// Sets the theme in appearance.json. If the vault follows the system's light/dark mode ("system")
    /// and Pyralis switches macOS's mode, that's left as it is; otherwise light/dark is set to match.
    private static func setObsidianAppearance(_ theme: ThemeDef, in vault: URL, config: PyralisConfig) {
        let file = vault.appendingPathComponent("appearance.json")
        let original = try? Data(contentsOf: file)
        var settings = original.flatMap { (try? JSONSerialization.jsonObject(with: $0)) as? [String: Any] } ?? [:]
        settings["cssTheme"] = theme.obsidian.name
        if !(settings["theme"] as? String == "system" && config.applyAppearance) {
            settings["theme"] = theme.light ? "moonstone" : "obsidian" // Obsidian's names for light and dark
        }
        guard let updated = try? JSONSerialization.data(withJSONObject: settings,
                                                        options: [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]),
              updated != original else { return }
        // Keep one copy of the original, like every other file Pyralis edits.
        let backup = URL(fileURLWithPath: file.path + ".pyralis-backup")
        if let original, !FileManager.default.fileExists(atPath: backup.path) {
            try? original.write(to: backup)
        }
        do {
            try updated.write(to: file, options: .atomic)
        } catch {
            NSLog("Pyralis: could not write \(file.path): \(error)")
        }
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
