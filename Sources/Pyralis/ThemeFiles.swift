// Themes as files: one JSON file per theme, the file name is its id (nord.json → "nord", also the name of
// its wallpaper folder). The format is described in docs/themes.md.
//   • Built-in themes: in the app, Contents/Resources/themes/ (from Resources/themes/ in the repo).
//   • Your own: ~/.config/pyralis/themes/. One with the same name as a built-in theme replaces it.
// Only `palette` is required; everything else has a default worked out from it. Every value is checked
// before it's used (colours look like "#RRGGBB", names can't hold quotes, backslashes or line breaks),
// because they end up in other apps' config files. A file with a mistake is skipped, and the flame menu
// and the picker say what's wrong.
// Costs nothing while idle: the files are read at start and again when a picker or the flame menu opens.

import Foundation

enum ThemeLibrary {
    private static let lock = NSLock() // the themes are also read off the main thread (applying, folders)
    private static var loaded: [ThemeDef] = [.macOS]
    private static var found: [String] = []

    /// Every theme, A–Z by name, with the macOS theme last.
    static var themes: [ThemeDef] { lock.withLock { loaded } }
    /// What's wrong with your own theme files, in plain words.
    static var problems: [String] { lock.withLock { found } }

    static var builtInFolder: URL? { Bundle.main.resourceURL?.appendingPathComponent("themes", isDirectory: true) }
    static var userFolder: URL { Paths.configDir.appendingPathComponent("themes", isDirectory: true) }

    static func reload() {
        var byID: [String: ThemeDef] = [:]
        var problems: [String] = []
        if let folder = builtInFolder {
            for result in read(folder, builtIn: true) {
                switch result {
                case .success(let theme): byID[theme.id] = theme
                case .failure(let problem): NSLog("Pyralis: built-in theme \(problem.message)")
                }
            }
        }
        for result in read(userFolder, builtIn: false) { // after the built-in ones, so they can replace them
            // (macos.json: your changes to the macOS theme, which goes last below)
            switch result {
            case .success(let theme): byID[theme.id] = theme
            case .failure(let problem): problems.append(problem.message)
            }
        }
        let macOS = byID.removeValue(forKey: ThemeDef.macOS.id) ?? .macOS
        let sorted = byID.values.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
        let before = self.problems
        lock.withLock {
            loaded = sorted + [macOS]
            found = problems
        }
        for problem in problems where !before.contains(problem) { NSLog("Pyralis: \(problem)") } // once, not on every open
    }

    /// Every .json file in a folder, as a theme or what's wrong with it.
    private static func read(_ folder: URL, builtIn: Bool) -> [Result<ThemeDef, ThemeFileProblem>] {
        let files = (try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)) ?? []
        return files.filter { $0.pathExtension.lowercased() == "json" }
            .sorted { $0.lastPathComponent < $1.lastPathComponent }
            .map { file in
                Result { try load(file, builtIn: builtIn) }
                    .mapError { $0 as? ThemeFileProblem ?? ThemeFileProblem("Theme file \"\(file.lastPathComponent)\": \($0)") }
            }
    }

    static func load(_ url: URL, builtIn: Bool) throws -> ThemeDef {
        let fileName = url.lastPathComponent
        let id = url.deletingPathExtension().lastPathComponent
        guard id.range(of: "^[a-z0-9][a-z0-9-]*$", options: .regularExpression) != nil else {
            throw ThemeFileProblem("Theme file \"\(fileName)\": use only lowercase letters, numbers and dashes in its name, like my-theme.json")
        }
        guard id != ThemeDef.macOSLight.id else {
            throw ThemeFileProblem("Theme file \"\(fileName)\": that name belongs to the macOS theme, pick another one")
        }
        let data: Data
        do { data = try Data(contentsOf: url) } catch { throw ThemeFileProblem("Theme file \"\(fileName)\" couldn't be read") }
        if id == ThemeDef.macOS.id { return try macOSWithChanges(data, fileName: fileName) }
        let decoder = JSONDecoder()
        decoder.allowsJSON5 = true // comments and a comma after the last item are fine
        let file: ThemeFile
        do {
            file = try decoder.decode(ThemeFile.self, from: data)
        } catch {
            throw ThemeFileProblem("Theme file \"\(fileName)\": \(describe(error))")
        }
        return try file.theme(id: id, builtIn: builtIn, check: Check(file: fileName))
    }

    /// macos.json: your changes to the macOS theme (flame › Save Changes to macOS…). Only Appearance (`macos`)
    /// and four apps can be changed; the colours stay Apple's. A saved Ghostty or VS Code theme is then used
    /// all the time instead of switching with the Mac. Checked like any theme file.
    private static func macOSWithChanges(_ data: Data, fileName: String) throws -> ThemeDef {
        let decoder = JSONDecoder()
        decoder.allowsJSON5 = true
        let changes: MacOSChanges
        do {
            changes = try decoder.decode(MacOSChanges.self, from: data) // the right kinds of values
        } catch {
            throw ThemeFileProblem("Theme file \"\(fileName)\": \(describe(error))")
        }
        let json = (try? JSONSerialization.jsonObject(with: data, options: .json5Allowed)) as? [String: Any] ?? [:]
        let apps = json["apps"] as? [String: Any] ?? [:]
        let allowedApps: Set = ["omnishell", "ghostty", "vscode", "obsidian"]
        let extra = Set(json.keys).subtracting(["macos", "apps"]).sorted() + Set(apps.keys).subtracting(allowedApps).sorted().map { "apps.\($0)" }
        guard extra.isEmpty else {
            throw ThemeFileProblem("Theme file \"\(fileName)\" changes the macOS theme: only \"macos\" and the apps "
                                   + "omnishell, ghostty, vscode and obsidian can go in it, not \(extra.map { "\"\($0)\"" }.joined(separator: ", "))")
        }
        // The macOS theme written out as a theme file, with your changes on top, then read like any theme file.
        let m = ThemeDef.macOS
        var merged = ThemeJSON.dictionary(from: m)
        merged["macos"] = (merged["macos"] as? [String: Any] ?? [:]).merging(json["macos"] as? [String: Any] ?? [:]) { $1 }
        merged["apps"] = (merged["apps"] as? [String: Any] ?? [:]).merging(apps) { $1 }
        let file = try decoder.decode(ThemeFile.self, from: JSONSerialization.data(withJSONObject: merged))
        let p = try file.theme(id: m.id, builtIn: true, check: Check(file: fileName))
        var theme = ThemeDef(id: m.id, name: m.name, omnishell: p.omnishell, ghostty: changes.apps?.ghostty == nil ? m.ghostty : p.ghostty,
                             background: m.background, surface: m.surface, text: m.text, accent: m.accent, accent2: m.accent2,
                             swatches: m.swatches, bat: m.bat, vscode: p.vscode, vscodeExtension: p.vscodeExtension,
                             vscodeOpenVSXExtension: p.vscodeOpenVSXExtension, nvim: m.nvim, nvimPlugin: m.nvimPlugin,
                             obsidian: p.obsidian, mac: p.mac, palette: m.palette, terminal: m.terminal, auto: true)
        theme.ghosttyFollowsMac = changes.apps?.ghostty == nil
        theme.vscodeFollowsMac = changes.apps?.vscode == nil
        return theme
    }

    /// A decoding mistake, the way you'd explain it to someone.
    private static func describe(_ error: Error) -> String {
        func path(_ keys: [CodingKey]) -> String {
            keys.map { $0.intValue.map { "[\($0)]" } ?? $0.stringValue }.joined(separator: ".")
                .replacingOccurrences(of: ".[", with: "[")
        }
        switch error {
        case DecodingError.keyNotFound(let key, let context):
            return "\"\(path(context.codingPath + [key]))\" is missing"
        case DecodingError.typeMismatch(let type, let context):
            let wanted = type == Bool.self ? "true or false"
                : type == String.self ? "text in \"quotes\""
                : "\(type)".hasPrefix("Array") ? "a list in [ ]"
                : "a group in { }"
            return "\"\(path(context.codingPath))\" should be \(wanted)"
        case DecodingError.valueNotFound(_, let context):
            return "\"\(path(context.codingPath))\" is empty"
        case DecodingError.dataCorrupted(let context):
            let details = (context.underlyingError as NSError?)?.userInfo[NSDebugDescriptionErrorKey] as? String ?? ""
            if let range = details.range(of: #"line \d+"#, options: .regularExpression) {
                return "typo around \(details[range])"
            }
            return "it isn't valid JSON"
        default:
            return "it couldn't be read"
        }
    }
}

struct ThemeFileProblem: Error {
    let message: String
    init(_ message: String) { self.message = message }
}

/// Checks the values of one theme file.
private struct Check {
    let file: String

    func fail(_ key: String, _ what: String) -> ThemeFileProblem {
        ThemeFileProblem("Theme file \"\(file)\": \"\(key)\" \(what)")
    }

    func colour(_ value: String, _ key: String) throws -> String {
        guard value.range(of: "^#[0-9A-Fa-f]{6}$", options: .regularExpression) != nil else {
            throw fail(key, "should be a colour like \"#1E1E2E\"")
        }
        return value
    }

    func colours(_ values: [String], _ key: String, count: ClosedRange<Int>) throws -> [String] {
        guard count.contains(values.count) else {
            throw fail(key, count.count == 1 ? "should have \(count.lowerBound) colours"
                                             : "should have \(count.lowerBound) to \(count.upperBound) colours")
        }
        return try values.enumerated().map { try colour($0.element, "\(key)[\($0.offset)]") }
    }

    /// A name that goes into other apps' config files: one line, no quotes or backslashes.
    func text(_ value: String, _ key: String) throws -> String {
        let bad = CharacterSet(charactersIn: "\"\\").union(.controlCharacters).union(.newlines)
        guard !value.trimmingCharacters(in: .whitespaces).isEmpty, value.count <= 120,
              value.rangeOfCharacter(from: bad) == nil else {
            throw fail(key, "should be a short name on one line, without \" or \\")
        }
        return value
    }

    func word(_ value: String, _ key: String, pattern: String, like example: String) throws -> String {
        guard value.range(of: pattern, options: .regularExpression) != nil else {
            throw fail(key, "should look like \"\(example)\"")
        }
        return value
    }
}

/// macos.json as written: both parts optional.
private struct MacOSChanges: Decodable {
    var macos: ThemeFile.MacOS?
    var apps: ThemeFile.Apps?
}

/// A theme file as written. Only `palette` is required.
private struct ThemeFile: Decodable {
    var name: String?
    var light: Bool?
    var palette: Palette
    var colors: Colors?
    var terminal: Terminal?
    var macos: MacOS?
    var apps: Apps?

    struct Colors: Decodable {
        var background, surface, text, subtext, accent, accent2: String?
        var swatches: [String]?
    }

    struct Terminal: Decodable {
        var background, foreground, cursor, cursorText, selectionBackground, selectionForeground: String?
        var ansi: [String]?
    }

    struct MacOS: Decodable {
        var accent: String?     // one of macOS's eight, or "multicolor"
        var tint: String?
        var appearance: String? // light, dark or auto
        var highlight: String?  // "automatic" or a colour
        var iconStyle: String?  // "tinted-auto" …
        var iconColor: String?  // "automatic", a macOS colour name, or a colour
    }

    struct Apps: Decodable {
        var omnishell: String?
        var ghostty: [String]?
        var bat: String?
        var vscode: VSCode?
        var neovim: Neovim?
        var obsidian: ObsidianTheme?

        struct VSCode: Decodable {
            var themes: [String]?
            var `extension`: String?
            var openVSXExtension: String?
        }

        struct Neovim: Decodable {
            var colorscheme: String
            var plugin: String?
            var pluginName: String?
        }
    }

    private static let repo = "^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$"
    private static let simpleName = "^[A-Za-z0-9_.-]+$"

    func theme(id: String, builtIn: Bool, check: Check) throws -> ThemeDef {
        let p = palette
        for (name, hex) in p.named { _ = try check.colour(hex, "palette.\(name)") }

        let name = try check.text(self.name ?? id.split(separator: "-").map { $0.capitalized }.joined(separator: " "), "name")

        // The picker card, borders and welcome window.
        let c = colors
        let background = try check.colour(c?.background ?? p.base, "colors.background")
        let surface = try check.colour(c?.surface ?? p.surface, "colors.surface")
        let text = try check.colour(c?.text ?? p.text, "colors.text")
        let subtext = try c?.subtext.map { try check.colour($0, "colors.subtext") } // nil: worked out (ColorExports.swift)
        let accent = try check.colour(c?.accent ?? p.mauve, "colors.accent")
        let accent2 = try check.colour(c?.accent2 ?? p.blue, "colors.accent2")
        let swatches = try check.colours(c?.swatches ?? [p.red, p.peach, p.yellow, p.green, p.blue, p.mauve],
                                         "colors.swatches", count: 1...8)

        // Kitty, WezTerm, Alacritty (and Ghostty without a Ghostty theme).
        let t = terminal
        let ansi = t?.ansi ?? [p.surface, p.red, p.green, p.yellow, p.blue, p.mauve, p.sapphire, p.text,
                               p.overlay, p.red, p.green, p.yellow, p.blue, p.mauve, p.sapphire, p.text]
        let terminalColors = TerminalColors(
            background: try check.colour(t?.background ?? p.base, "terminal.background"),
            foreground: try check.colour(t?.foreground ?? p.text, "terminal.foreground"),
            cursor: try check.colour(t?.cursor ?? p.text, "terminal.cursor"),
            cursorText: try check.colour(t?.cursorText ?? p.base, "terminal.cursorText"),
            selectionBackground: try check.colour(t?.selectionBackground ?? p.surface, "terminal.selectionBackground"),
            selectionForeground: try check.colour(t?.selectionForeground ?? p.text, "terminal.selectionForeground"),
            palette: try check.colours(ansi, "terminal.ansi", count: 16...16))

        // macOS colours: the accent is the closest of Apple's eight unless the file says which.
        let tint = try check.colour(macos?.tint ?? accent, "macos.tint")
        var mac = MacColors(accent: .closest(to: tint), tint: tint)
        if let wanted = macos?.accent {
            if wanted.lowercased() == "multicolor" {
                mac.multicolor = true
            } else if let match = MacColors.Accent(name: wanted) {
                mac = MacColors(accent: match, tint: tint)
                mac.multicolor = false
            } else {
                throw check.fail("macos.accent", "should be multicolor or one of "
                                 + MacColors.Accent.allCases.map(\.name).joined(separator: ", "))
            }
        }
        try readLook(into: &mac, check: check)
        // Apps. Leave one out and it gets its own default look, light or dark to match.
        let a = apps
        let omnishell = try check.word(a?.omnishell ?? "native", "apps.omnishell", pattern: "^[A-Za-z0-9_-]+$", like: "catppuccin")
        let ghostty = try (a?.ghostty ?? []).enumerated().map { try check.text($0.element, "apps.ghostty[\($0.offset)]") }
        let bat = try check.text(a?.bat ?? "ansi", "apps.bat")
        let vscode = try (a?.vscode?.themes ?? []).enumerated().map { try check.text($0.element, "apps.vscode.themes[\($0.offset)]") }
        let vscodeExtension = try a?.vscode?.extension.map {
            try check.word($0, "apps.vscode.extension", pattern: "^[A-Za-z0-9][A-Za-z0-9-]*\\.[A-Za-z0-9][A-Za-z0-9-]*$",
                           like: "catppuccin.catppuccin-vsc")
        }
        let vscodeOpenVSXExtension = try a?.vscode?.openVSXExtension.map {
            try check.word($0, "apps.vscode.openVSXExtension", pattern: "^[A-Za-z0-9][A-Za-z0-9-]*\\.[A-Za-z0-9][A-Za-z0-9-]*$",
                           like: "catppuccin.catppuccin-vsc")
        }
        let nvim = try check.word(a?.neovim?.colorscheme ?? "default", "apps.neovim.colorscheme",
                                  pattern: Self.simpleName, like: "kanagawa-lotus")
        let nvimPlugin = try a?.neovim?.plugin.map { repo in
            NeovimPlugin(repo: try check.word(repo, "apps.neovim.plugin", pattern: Self.repo, like: "rebelot/kanagawa.nvim"),
                         name: try a?.neovim?.pluginName.map {
                             try check.word($0, "apps.neovim.pluginName", pattern: Self.simpleName, like: "rose-pine")
                         })
        }
        let obsidian = try a?.obsidian.map { theme in
            let folder = try check.text(theme.name, "apps.obsidian.name")
            guard !folder.contains("/"), !folder.hasPrefix(".") else {
                throw ThemeFileProblem("Theme file \"\(check.file)\": \"apps.obsidian.name\" can't contain / or start with a dot")
            }
            return ObsidianTheme(name: folder,
                                 repo: try theme.repo.map { try check.word($0, "apps.obsidian.repo", pattern: Self.repo, like: "catppuccin/obsidian") })
        }

        return ThemeDef(id: id, name: name, omnishell: omnishell, ghostty: ghostty,
                        background: background, surface: surface, text: text, accent: accent, accent2: accent2,
                        swatches: swatches, bat: bat, vscode: vscode, vscodeExtension: vscodeExtension,
                        vscodeOpenVSXExtension: vscodeOpenVSXExtension,
                        nvim: nvim, nvimPlugin: nvimPlugin, obsidian: obsidian,
                        mac: mac, palette: p, terminal: terminalColors,
                        light: light ?? false, builtIn: builtIn, subtext: subtext)
    }

    /// The rest of System Settings › Appearance (docs/themes.md). Each one is optional.
    private func readLook(into mac: inout MacColors, check: Check) throws {
        guard let m = macos else { return }
        if let value = m.appearance {
            guard let mode = MacLook.Mode(rawValue: value.lowercased()) else {
                throw check.fail("macos.appearance", "should be light, dark or auto")
            }
            mac.appearance = mode
        }
        if let value = m.highlight {
            mac.highlight = value.lowercased() == "automatic"
                ? .automatic : .color(try check.colour(value, "macos.highlight").uppercased())
        }
        if let value = m.iconStyle {
            guard let style = MacLook.IconStyle(name: value) else {
                throw check.fail("macos.iconStyle", "should be one of "
                                 + MacLook.IconStyle.allCases.map(\.name).joined(separator: ", "))
            }
            mac.iconStyle = style
        }
        if let value = m.iconColor {
            if value.hasPrefix("#") { _ = try check.colour(value, "macos.iconColor") }
            guard let color = MacLook.IconColor(setting: value) else {
                throw check.fail("macos.iconColor", "should be automatic, hardware, a macOS colour like purple, or a colour like \"#1E1E2E\"")
            }
            mac.iconColor = color
        }
    }
}
