// Code editors: VS Code, VSCodium and Cursor (a colour theme per editor, its extension installed
// on first start or on demand) and Neovim with LazyVim (a plugin file + the current theme file).

import Foundation

extension Applier {
    // MARK: VS Code, VSCodium, Cursor

    private struct Editor {
        let name: String
        let settings: String    // settings.json, relative to your home folder
        let extensions: String  // where its extensions are installed, relative to your home folder
        let app: String         // the app's name in /Applications
        let tool: String        // its command-line tool (inside the app), used to install a missing theme
        let openVSX: Bool       // gets its extensions from Open VSX instead of Microsoft's marketplace
    }

    /// The extension with this theme's VS Code themes, from the store this editor uses. Some themes are
    /// only on one of them, so a theme file can name a different one for Open VSX (VSCodium, Cursor).
    private static func extensionID(of theme: ThemeDef, for editor: Editor) -> String? {
        editor.openVSX ? (theme.vscodeOpenVSXExtension ?? theme.vscodeExtension) : theme.vscodeExtension
    }

    private static let editors = [
        Editor(name: "VS Code", settings: "Library/Application Support/Code/User/settings.json",
               extensions: ".vscode/extensions", app: "Visual Studio Code", tool: "code", openVSX: false),
        Editor(name: "VSCodium", settings: "Library/Application Support/VSCodium/User/settings.json",
               extensions: ".vscode-oss/extensions", app: "VSCodium", tool: "codium", openVSX: true),
        Editor(name: "Cursor", settings: "Library/Application Support/Cursor/User/settings.json",
               extensions: ".cursor/extensions", app: "Cursor", tool: "cursor", openVSX: true),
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
            // The macOS theme: the editor's own Auto, switching between its built-in light and dark theme
            // with the Mac (unless you saved a VS Code theme into it). Any other theme turns that off again,
            // or the editor would ignore it.
            let follows = theme.auto && theme.vscodeFollowsMac
            setSetting("window.autoDetectColorScheme", follows ? "true" : "false", in: settings, add: follows)
            if follows {
                setSetting("workbench.preferredLightColorTheme", "\"Default Light Modern\"", in: settings)
                setSetting("workbench.preferredDarkColorTheme", "\"Default Dark Modern\"", in: settings)
                continue
            }
            if let value = installedTheme(theme, in: editor) {
                setColorTheme(value, in: settings)
                continue
            }
            // Not installed yet (normally the first-start install already did it): use VS Code's own
            // light or dark theme for now so it already matches, then install it and switch once that's done.
            setColorTheme(theme.light ? "Default Light Modern" : "Default Dark Modern", in: settings)
            if let id = extensionID(of: theme, for: editor) { install([id], in: editor) { _ in } }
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
        if store.config.applyNeovim && !store.state.restored { writeNeovimPlugins() } // not after a Restore
        prepareObsidian(store: store)
        guard store.config.applyVSCode else { return }
        for editor in editors where !store.state.editorThemes.contains(editor.name) && cli(of: editor) != nil {
            let missing = ThemeDef.all.filter { $0.builtIn && installedTheme($0, in: editor) == nil }
                .compactMap { extensionID(of: $0, for: editor) }
            install(missing, in: editor) { succeeded in
                guard succeeded else { return }
                store.state.editorThemes.append(editor.name)
                store.saveState()
            }
        }
    }

    /// The first command-line tool of this editor that exists, or nil if the editor isn't installed.
    private static func cli(of editor: Editor) -> URL? {
        if let tool = appURL(editor.app)?.appendingPathComponent("Contents/Resources/app/bin/\(editor.tool)"),
           FileManager.default.isExecutableFile(atPath: tool.path) {
            return tool
        }
        return commandPath(editor.tool)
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

    /// What one editor uses right now, and what the theme would set (for ThemeChanges.swift).
    struct EditorChoice {
        let editor: String       // "VS Code"
        let value: String        // workbench.colorTheme
        let openVSX: Bool        // VSCodium, Cursor
        let expected: String     // what picking the theme sets
        let extensions: URL      // the editor's extensions folder

        /// The extension that colour theme comes from (nil: built into the editor). Reads every installed
        /// extension's package.json, so only asked when saving, not each time the menu opens.
        var extensionID: String? { colorThemeOwners(in: extensions)[value] }
    }

    /// Every editor you have with a colour theme set. Not for the macOS theme while the editor follows the
    /// Mac with its own light and dark theme: workbench.colorTheme isn't used then.
    static func editorChoices(for theme: ThemeDef) -> [EditorChoice] {
        guard !(theme.auto && theme.vscodeFollowsMac) else { return [] }
        return editors.compactMap { editor in
            let settings = Paths.home.appendingPathComponent(editor.settings)
            guard let data = try? Data(contentsOf: settings),
                  let json = (try? JSONSerialization.jsonObject(with: data, options: .json5Allowed)) as? [String: Any],
                  let value = json["workbench.colorTheme"] as? String, !value.isEmpty else { return nil }
            let expected = installedTheme(theme, in: editor) ?? (theme.light ? "Default Light Modern" : "Default Dark Modern")
            return EditorChoice(editor: editor.name, value: value, openVSX: editor.openVSX, expected: expected,
                                extensions: Paths.home.appendingPathComponent(editor.extensions))
        }
    }

    /// Colour theme (its settings value or label) → the id of the extension it comes from ("publisher.name").
    nonisolated private static func colorThemeOwners(in folder: URL) -> [String: String] {
        var found: [String: String] = [:]
        let extensions = (try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)) ?? []
        for extensionFolder in extensions {
            guard let data = try? Data(contentsOf: extensionFolder.appendingPathComponent("package.json")),
                  let package = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any],
                  let publisher = package["publisher"] as? String, let name = package["name"] as? String,
                  let themes = (package["contributes"] as? [String: Any])?["themes"] as? [[String: Any]] else { continue }
            for theme in themes {
                for key in ["label", "id"] { if let value = theme[key] as? String { found[value] = "\(publisher).\(name)" } }
            }
        }
        return found
    }

    /// The settings value for this theme if one of its VS Code themes is installed in that editor.
    private static func installedTheme(_ theme: ThemeDef, in editor: Editor) -> String? {
        let installed = installedColorThemes(in: Paths.home.appendingPathComponent(editor.extensions))
        return theme.vscode.lazy.compactMap { installed[$0] }.first
    }

    private static func setColorTheme(_ value: String, in settings: URL) {
        setSetting("workbench.colorTheme", "\"\(value)\"", in: settings)
    }

    /// settings.json may contain comments, so edit the one line instead of rewriting it as JSON.
    /// VS Code notices the change and switches by itself. `value` is written as it is: a quoted string
    /// or true/false. With `add` false, a setting that isn't there yet is left out.
    private static func setSetting(_ name: String, _ value: String, in settings: URL, add: Bool = true) {
        let key = "\"\(name)\""
        // An editor that's installed but has never saved a setting has no settings.json yet.
        if !FileManager.default.fileExists(atPath: settings.path) {
            guard add else { return }
            try? FileManager.default.createDirectory(at: settings.deletingLastPathComponent(), withIntermediateDirectories: true)
            writeIfChanged("{\n    \(key): \(value)\n}\n", to: settings)
            return
        }
        editLines(of: settings) { lines in
            var out = lines
            if let index = out.firstIndex(where: { $0.trimmingCharacters(in: .whitespaces).hasPrefix(key) }) {
                let line = out[index]
                let indent = line.prefix { $0 == " " || $0 == "\t" }
                let comma = line.trimmingCharacters(in: .whitespaces).hasSuffix(",") ? "," : ""
                out[index] = "\(indent)\(key): \(value)\(comma)"
            } else if add, let brace = out.firstIndex(where: { $0.trimmingCharacters(in: .whitespaces) == "{" }) {
                out.insert("    \(key): \(value),", at: brace + 1)
            }
            return out
        }
    }

    // MARK: Neovim (LazyVim)

    /// The theme plugins Pyralis adds to LazyVim: every theme's `apps.neovim.plugin` (theme files).
    /// LazyVim already comes with Tokyo Night and Catppuccin, and "quiet" (Monolith) is built into Neovim.
    /// They only load when used, so Neovim doesn't get slower.
    private static var neovimSpec: String {
        let plugins = Dictionary(ThemeDef.all.compactMap(\.nvimPlugin).map { ($0.repo.lowercased(), $0) },
                                 uniquingKeysWith: { first, _ in first })
            .sorted { $0.key < $1.key }
            .map { _, plugin in
                "  { \"\(plugin.repo)\", " + (plugin.name.map { "name = \"\($0)\", " } ?? "") + "lazy = true },"
            }
        return neovimSpecStart + plugins.joined(separator: "\n") + "\n" + neovimSpecEnd
    }

    private static let neovimSpecStart = """
    -- Written by Pyralis (changes here get replaced).
    -- Adds the theme plugins Pyralis needs (they only load when they're used). Once you've picked a
    -- theme in Pyralis, LazyVim uses it: it lives in ~/.config/nvim/pyralis-theme.lua. Until then,
    -- your own colour scheme is left alone.
    return {

    """

    private static let neovimSpecEnd = """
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
              let nvim = commandPath("nvim") else { return }
        // Every running Neovim listens on a socket in $TMPDIR/nvim.<user>/. Ask each one to load the new theme.
        // (A Neovim that was opened before Pyralis first added its theme plugins needs a restart once.)
        let sockets = Paths.expand(NSTemporaryDirectory()).appendingPathComponent("nvim.\(NSUserName())", isDirectory: true)
        let folders = (try? FileManager.default.contentsOfDirectory(at: sockets, includingPropertiesForKeys: nil)) ?? []
        for folder in folders {
            let files = (try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)) ?? []
            for socket in files where socket.lastPathComponent.hasPrefix("nvim.") {
                let reload = Process()
                reload.executableURL = nvim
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
}
