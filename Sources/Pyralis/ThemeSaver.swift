// Your changes as a theme (flame menu):
//   • Save Changes to <theme>…   → ~/.config/pyralis/themes/<id>.json: the theme + what you changed
//                                  (ThemeChanges.swift). For a built-in theme that's your own version of it.
//   • Save as New Theme…         → a new theme file with a name you choose, plus its wallpaper folder.
//   • Undo Changes to <theme>    → the theme applied again as it's saved (your unsaved changes go).
//   • Undo to Original <theme>…  → your version of a built-in theme goes to the Bin.
// The new file starts from the theme's own file (yours, else the built-in one; the macOS theme is written
// out from code) and only the changed values are filled in. Before it's saved it's loaded the same way the
// picker loads it, so a save can't leave a broken theme behind. A file of yours that gets replaced is kept
// once as <id>.json.pyralis-backup.
// The wallpaper on the main screen goes with it: one already in the theme's folder is just remembered, any
// other is copied in (the original stays where it is, and nothing in the folder is ever replaced).
// Only runs when you click one of the menu items.

import AppKit

@MainActor
enum ThemeSaver {
    private static let files = FileManager.default

    // MARK: Menu items

    /// "Save Changes to <theme>…": asks first, with the list of changes.
    static func saveChanges(store: Store) {
        let theme = store.theme
        let changes = ThemeChanges.find(for: theme, store: store)
        guard !changes.isEmpty else { return }
        let alert = NSAlert()
        alert.messageText = "Save your changes to \(theme.name)?"
        let afterwards = hasOriginal(theme.id)
            ? "Picking \(theme.name) gives you these from now on. Undo to Original \(theme.name)… in this menu brings back how it came with Pyralis."
            : "Picking \(theme.name) gives you these from now on."
        alert.informativeText = list(changes) + "\n\n" + (theme.auto ? macOSNotes(changes) : "") + afterwards
        alert.addButton(withTitle: "Save")
        alert.addButton(withTitle: "Cancel")
        NSApp.activate()
        guard alert.runModal() == .alertFirstButtonReturn else { return }
        Task { await save(changes, from: theme, as: theme.id, name: nil, store: store) }
    }

    /// "Save as New Theme…": asks for a name, then makes the theme and its wallpaper folder.
    static func saveAsNew(store: Store) {
        let theme = store.state.restored ? ThemeDef.named(store.state.theme) : store.theme
        let changes = store.state.restored ? [] : ThemeChanges.find(for: theme, store: store)
        let field = NSTextField(frame: NSRect(x: 0, y: 0, width: 280, height: 24))
        field.placeholderString = "My \(theme.name)"
        var problem: String?
        while true {
            let alert = NSAlert()
            alert.messageText = "Save as a new theme"
            let what = changes.isEmpty
                ? "\(theme.name) as it is now, with the wallpaper on your main screen."
                : "\(theme.name) with your changes:\n" + list(changes)
            alert.informativeText = (problem.map { "⚠️ \($0)\n\n" } ?? "") + "Give it a name. It gets " + what
            alert.accessoryView = field
            alert.addButton(withTitle: "Save")
            alert.addButton(withTitle: "Cancel")
            alert.window.initialFirstResponder = field
            NSApp.activate()
            guard alert.runModal() == .alertFirstButtonReturn else { return }
            let name = field.stringValue.trimmingCharacters(in: .whitespaces)
            let id = themeID(for: name)
            if name.isEmpty {
                problem = "Type a name first."
            } else if name.rangeOfCharacter(from: CharacterSet(charactersIn: "\"\\").union(.newlines)) != nil || name.count > 60 {
                problem = "Use a short name without \" or \\."
            } else if id.isEmpty {
                problem = "Use some letters or numbers in the name."
            } else if ThemeDef.all.contains(where: { $0.id == id }) || id == ThemeDef.macOSLight.id
                        || files.fileExists(atPath: userFile(id).path) {
                problem = "There's already a theme called \(name). Pick another name."
            } else {
                Task { await save(changes, from: theme, as: id, name: name, store: store) }
                return
            }
        }
    }

    /// "Undo Changes to <theme>": the theme applied again as it's saved, with its wallpaper, so whatever you
    /// changed by hand since goes back. No question first: it's what picking the theme again does.
    static func undoChanges(store: Store) {
        let theme = store.theme
        NSLog("Pyralis: undoing your changes to \(theme.name)")
        apply(theme, store: store, wallpaper: ThemeChanges.wallpaper(for: theme, store: store))
    }

    /// "Undo to Original <theme>…": your version of a built-in theme goes to the Bin.
    static func reset(store: Store) {
        let theme = store.theme
        guard canReset(theme) else { return }
        let alert = NSAlert()
        alert.messageText = "Undo to the original \(theme.name), as it came with Pyralis?"
        alert.informativeText = "Your version (\(theme.id).json in your themes folder) goes to the Bin, and "
            + "\(theme.name) goes back to its own colours, settings and first wallpaper. The pictures in its folder stay."
        alert.addButton(withTitle: "Undo to Original")
        alert.addButton(withTitle: "Cancel")
        NSApp.activate()
        guard alert.runModal() == .alertFirstButtonReturn else { return }
        do {
            try files.trashItem(at: userFile(theme.id), resultingItemURL: nil)
        } catch {
            fail("Couldn't move \(theme.id).json to the Bin", error)
            return
        }
        NSLog("Pyralis: reset \(theme.name) to the built-in version")
        store.state.wallpapers[theme.id] = nil // back to its first wallpaper
        store.reloadConfig() // reads the theme files again
        guard !store.state.restored else { store.saveState(); return }
        apply(store.theme, store: store, wallpaper: ThemeChanges.wallpaper(for: store.theme, store: store))
    }

    /// Can this theme be deleted? Only your own: not a built-in one (or your version of it) or the macOS theme.
    static func canDelete(_ theme: ThemeDef) -> Bool {
        !theme.auto && !hasOriginal(theme.id) && files.fileExists(atPath: userFile(theme.id).path)
    }

    /// "Delete <theme>…": asks first, then moves its theme file (and, ticked by default, its wallpaper folder)
    /// to the Bin, so it can still be taken back out. Pyralis then switches to the macOS theme.
    static func delete(store: Store) {
        let theme = store.theme
        guard canDelete(theme) else { return }
        let folder = store.wallpaperRoot.appendingPathComponent(theme.id, isDirectory: true)
        let pictures = WallpaperScanner.scan(root: folder).count
        let hasFolder = files.fileExists(atPath: folder.path)
        let alert = NSAlert()
        alert.messageText = "Delete the theme \u{201C}\(theme.name)\u{201D}?"
        alert.informativeText = "Its theme file (\(theme.id).json) goes to the Bin"
            + (hasFolder ? ", and its wallpaper folder too if ticked below" : "")
            + ". You can still get them back from the Bin.\n\nPyralis then switches to the macOS theme."
        if hasFolder {
            alert.showsSuppressionButton = true // the tick box under the text
            alert.suppressionButton?.title = "Also move its wallpaper folder to the Bin ("
                + (pictures == 1 ? "1 picture" : "\(pictures) pictures") + ")"
            alert.suppressionButton?.state = .on
        }
        let deleteButton = alert.addButton(withTitle: "Delete")
        deleteButton.hasDestructiveAction = true
        alert.addButton(withTitle: "Cancel")
        NSApp.activate()
        guard alert.runModal() == .alertFirstButtonReturn else { return }
        let alsoFolder = hasFolder && alert.suppressionButton?.state == .on

        do {
            try files.trashItem(at: userFile(theme.id), resultingItemURL: nil)
        } catch {
            fail("Couldn't move \(theme.id).json to the Bin", error)
            return
        }
        let backup = URL(fileURLWithPath: userFile(theme.id).path + ".pyralis-backup")
        if files.fileExists(atPath: backup.path) { try? files.trashItem(at: backup, resultingItemURL: nil) }
        // Only the theme's own folder inside the wallpaper folder, never the wallpaper folder itself.
        if alsoFolder, !theme.id.isEmpty, folder.deletingLastPathComponent().standardizedFileURL.path == store.wallpaperRoot.standardizedFileURL.path {
            do {
                try files.trashItem(at: folder, resultingItemURL: nil)
            } catch {
                NSLog("Pyralis: couldn't move \(folder.path) to the Bin: \(error)")
            }
        }
        NSLog("Pyralis: deleted the \(theme.name) theme" + (alsoFolder ? " and its wallpaper folder" : ""))
        store.state.wallpapers[theme.id] = nil
        store.reloadConfig() // the theme is gone from the list
        let macOS = ThemeDef.named(ThemeDef.macOS.id)
        store.state.theme = macOS.id // so ThemeChanges.wallpaper(for:) and the rest look at the macOS theme
        apply(macOS, store: store, wallpaper: ThemeChanges.wallpaper(for: macOS, store: store))
    }

    /// Does a built-in theme with this id exist (so there's an original to go back to)? The macOS theme too.
    static func hasOriginal(_ id: String) -> Bool {
        if id == ThemeDef.macOS.id { return true }
        guard let folder = ThemeLibrary.builtInFolder else { return false }
        return files.fileExists(atPath: folder.appendingPathComponent("\(id).json").path)
    }

    /// Is there a version of yours over the built-in theme (what Undo to Original takes away)?
    static func canReset(_ theme: ThemeDef) -> Bool {
        hasOriginal(theme.id) && files.fileExists(atPath: userFile(theme.id).path)
    }

    // MARK: Saving

    /// The theme file's text with the changes filled in (also `Pyralis --changes`, which prints it).
    static func fileText(_ changes: [ThemeChange], from theme: ThemeDef, name: String?) async -> String {
        // Into the macOS theme itself: macos.json only holds your changes (ThemeLibrary puts them on top).
        let intoMacOS = theme.auto && name == nil
        var json = intoMacOS ? macOSChangesJSON() : baseJSON(for: theme)
        if let name { json["name"] = name }
        await fill(&json, with: changes, base: theme, intoMacOS: intoMacOS)
        return ThemeJSON.text(json)
    }

    private static func save(_ changes: [ThemeChange], from theme: ThemeDef, as id: String, name: String?,
                             store: Store) async {
        let text = await fileText(changes, from: theme, name: name)

        // Load it the way the picker will, before anything is written.
        let check = files.temporaryDirectory.appendingPathComponent("pyralis-\(UUID().uuidString)", isDirectory: true)
        defer { try? files.removeItem(at: check) }
        do {
            try files.createDirectory(at: check, withIntermediateDirectories: true)
            let file = check.appendingPathComponent("\(id).json")
            try text.write(to: file, atomically: true, encoding: .utf8)
            _ = try ThemeLibrary.load(file, builtIn: false)
        } catch {
            fail("The theme couldn't be saved", error)
            return
        }

        // Write it (a file of yours is kept once as .pyralis-backup first).
        let target = userFile(id)
        do {
            try files.createDirectory(at: ThemeLibrary.userFolder, withIntermediateDirectories: true)
            let backup = URL(fileURLWithPath: target.path + ".pyralis-backup")
            if files.fileExists(atPath: target.path), !files.fileExists(atPath: backup.path) {
                try files.copyItem(at: target, to: backup)
            }
            try text.write(to: target, atomically: true, encoding: .utf8)
        } catch {
            fail("Couldn't write \(target.lastPathComponent)", error)
            return
        }
        NSLog("Pyralis: saved \(target.lastPathComponent)")

        // The wallpaper: a new theme always gets the one on the main screen, a saved one only if it changed.
        var wallpaper: URL?
        let changedWallpaper = changes.lazy.compactMap { change -> URL? in
            if case .wallpaper(let url) = change.value, change.note == nil { return url }
            return nil
        }.first
        if let picture = name == nil ? changedWallpaper : mainScreenPicture() {
            wallpaper = theme.auto && id == theme.id && MacWallpapers.contains(picture.path)
                ? picture // the macOS theme keeps macOS's own where they are
                : keep(picture, in: store.wallpaperRoot.appendingPathComponent(id, isDirectory: true))
        }

        store.reloadConfig() // the new or changed theme file
        let saved = ThemeDef.named(id)
        guard saved.id == id else { return } // shouldn't happen: it loaded fine above
        if let wallpaper { store.state.wallpapers[id] = wallpaper.path }
        // Everything on screen already matches; this brings the rest in line (colour exports, Ghostty's
        // single theme, your onThemeChange commands) without touching the wallpaper.
        apply(saved, store: store, wallpaper: nil)
    }

    private static func apply(_ theme: ThemeDef, store: Store, wallpaper: URL?) {
        Applier.apply(theme, config: store.config)
        if let wallpaper {
            Applier.setWallpaper(wallpaper, config: store.config)
            store.state.wallpapers[theme.id] = wallpaper.path
        }
        store.state.theme = theme.id
        store.state.restored = false
        store.saveState()
    }

    /// Your macos.json as it is (empty if you haven't saved changes to the macOS theme yet).
    private static func macOSChangesJSON() -> [String: Any] {
        guard let data = try? Data(contentsOf: userFile(ThemeDef.macOS.id)) else { return [:] }
        return (try? JSONSerialization.jsonObject(with: data, options: .json5Allowed)) as? [String: Any] ?? [:]
    }

    /// What saving these into the macOS theme turns off, in words (or "").
    private static func macOSNotes(_ changes: [ThemeChange]) -> String {
        var notes: [String] = []
        for change in changes {
            switch change.value {
            case .appearance(let mode) where mode != .auto: notes.append("light/dark stops following the time of day")
            case .ghostty(let name) where name != Applier.ghosttyExpected(for: .macOS):
                notes.append("Ghostty uses \(change.now) all the time instead of switching with the Mac")
            case .vscode: notes.append("your code editor keeps its theme instead of switching with the Mac")
            default: break
            }
        }
        guard !notes.isEmpty else { return "" }
        return "The macOS theme keeps following the Mac otherwise, but with these: "
            + notes.joined(separator: "; ") + ".\n\n"
    }

    /// The theme's own file as JSON: yours if you have one, else the built-in one; the macOS theme from code.
    private static func baseJSON(for theme: ThemeDef) -> [String: Any] {
        let candidates = [userFile(theme.id), ThemeLibrary.builtInFolder?.appendingPathComponent("\(theme.id).json")]
        for file in candidates.compactMap({ $0 }) where !theme.auto {
            if let data = try? Data(contentsOf: file),
               let json = (try? JSONSerialization.jsonObject(with: data, options: .json5Allowed)) as? [String: Any] {
                return json
            }
        }
        return ThemeJSON.dictionary(from: theme)
    }

    /// Puts the changed values into the theme file's JSON.
    private static func fill(_ json: inout [String: Any], with changes: [ThemeChange], base: ThemeDef,
                             intoMacOS: Bool = false) async {
        var macos = json["macos"] as? [String: Any] ?? [:]
        var apps = json["apps"] as? [String: Any] ?? [:]
        var editors: [Applier.EditorChoice] = []
        for change in changes where change.note == nil {
            switch change.value {
            case .wallpaper: break // not in the file: the theme's folder and state.json
            case .appearance(let mode): macos["appearance"] = mode.rawValue
            case .accent(let accent): macos["accent"] = accent?.name ?? "multicolor"
            case .highlight(let highlight): macos["highlight"] = highlight.setting
            case .iconStyle(let style): macos["iconStyle"] = style.name
            case .iconColor(let color): macos["iconColor"] = color.setting
            case .omnishell(let name): apps["omnishell"] = name
            case .ghostty(let name):
                if intoMacOS, name == Applier.ghosttyExpected(for: .macOS) {
                    apps["ghostty"] = nil // back to the light/dark pair that switches with the Mac
                } else {
                    let light = intoMacOS ? !Appearance.isDark : (json["light"] as? Bool) ?? base.light
                    apps["ghostty"] = [singleGhosttyTheme(name, light: light)]
                }
            case .vscode(let choice): editors.append(choice)
            case .obsidian(let name):
                if name.isEmpty {
                    apps["obsidian"] = nil
                } else {
                    var theme: [String: Any] = ["name": name]
                    theme["repo"] = await obsidianRepo(for: name)
                    apps["obsidian"] = theme
                }
            }
        }
        if !editors.isEmpty {
            var vscode = apps["vscode"] as? [String: Any] ?? [:]
            // Yours first (the first one an editor has wins), then the theme's own as a fallback.
            var themes: [String] = []
            for name in editors.map(\.value) + (vscode["themes"] as? [String] ?? []) where !themes.contains(name) {
                themes.append(name)
            }
            vscode["themes"] = themes
            if let choice = editors.first(where: { !$0.openVSX }) { vscode["extension"] = choice.extensionID }
            if let choice = editors.first(where: { $0.openVSX }) {
                let id = choice.extensionID
                vscode["openVSXExtension"] = id == vscode["extension"] as? String ? nil : id
            }
            apps["vscode"] = vscode
        }
        json["macos"] = macos.isEmpty ? nil : macos
        json["apps"] = apps.isEmpty ? nil : apps
    }

    /// Ghostty's "light:A,dark:B" (the macOS theme's pair) as one theme: the half that matches the theme.
    private static func singleGhosttyTheme(_ value: String, light: Bool) -> String {
        let halves = value.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }
        let wanted = light ? "light:" : "dark:"
        guard halves.count > 1, let half = halves.first(where: { $0.hasPrefix(wanted) }) else { return value }
        return String(half.dropFirst(wanted.count))
    }

    /// The GitHub repo of an Obsidian community theme: from Pyralis's own themes, else from Obsidian's
    /// public list of community themes (one small download, only when saving). nil if it can't be found.
    private static func obsidianRepo(for name: String) async -> String? {
        if let known = ThemeDef.all.compactMap(\.obsidian).first(where: { $0.name == name && $0.repo != nil }) {
            return known.repo
        }
        guard let url = URL(string: "https://raw.githubusercontent.com/obsidianmd/obsidian-releases/HEAD/community-css-themes.json")
        else { return nil }
        var request = URLRequest(url: url)
        request.timeoutInterval = 10
        guard let (data, response) = try? await URLSession.shared.data(for: request),
              (response as? HTTPURLResponse)?.statusCode == 200,
              let list = (try? JSONSerialization.jsonObject(with: data)) as? [[String: Any]],
              let repo = list.first(where: { $0["name"] as? String == name })?["repo"] as? String,
              repo.range(of: "^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$", options: .regularExpression) != nil else {
            NSLog("Pyralis: couldn't find where the \(name) Obsidian theme comes from; saved without it")
            return nil
        }
        return repo
    }

    // MARK: Wallpaper

    /// The picture on the main screen, if it's a picture file (not a live or video wallpaper).
    private static func mainScreenPicture() -> URL? {
        guard let screen = NSScreen.screens.first, let url = NSWorkspace.shared.desktopImageURL(for: screen),
              WallpaperScanner.extensions.contains(url.pathExtension.lowercased()),
              files.fileExists(atPath: url.path) else { return nil }
        return url
    }

    /// The picture in `folder`: itself if it's already there, else a copy (the folder is made if needed).
    /// A different picture with the same name is never replaced: the copy gets " 2", " 3", … instead.
    private static func keep(_ picture: URL, in folder: URL) -> URL? {
        let picture = picture.standardizedFileURL
        if picture.deletingLastPathComponent().resolvingSymlinksInPath().path == folder.standardizedFileURL.resolvingSymlinksInPath().path {
            return picture
        }
        do {
            try files.createDirectory(at: folder, withIntermediateDirectories: true)
            let stem = picture.deletingPathExtension().lastPathComponent, ext = picture.pathExtension
            var target = folder.appendingPathComponent(picture.lastPathComponent)
            var number = 2
            while files.fileExists(atPath: target.path) {
                if files.contentsEqual(atPath: target.path, andPath: picture.path) { return target } // copied before
                target = folder.appendingPathComponent("\(stem) \(number).\(ext)")
                number += 1
            }
            try files.copyItem(at: picture, to: target) // copyItem never overwrites
            NSLog("Pyralis: copied \(picture.lastPathComponent) into \(folder.lastPathComponent)'s wallpapers")
            return target
        } catch {
            NSLog("Pyralis: couldn't copy the wallpaper into \(folder.path): \(error)")
            return nil
        }
    }

    // MARK: Small helpers

    static func userFile(_ id: String) -> URL { ThemeLibrary.userFolder.appendingPathComponent("\(id).json") }

    /// "Ristretto Light" → "ristretto-light" (the file and folder name).
    static func themeID(for name: String) -> String {
        let folded = name.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: nil).lowercased()
        let allowed = CharacterSet(charactersIn: "abcdefghijklmnopqrstuvwxyz0123456789")
        var id = ""
        for character in folded.unicodeScalars {
            if allowed.contains(character) {
                id.unicodeScalars.append(character)
            } else if !id.isEmpty, !id.hasSuffix("-") {
                id += "-"
            }
        }
        while id.hasSuffix("-") { id.removeLast() }
        return String(id.prefix(50))
    }

    private static func list(_ changes: [ThemeChange]) -> String {
        changes.map { "• " + $0.summary }.joined(separator: "\n")
    }

    private static func fail(_ what: String, _ error: Error) {
        NSLog("Pyralis: \(what): \(error)")
        let alert = NSAlert()
        alert.messageText = what
        alert.informativeText = (error as? ThemeFileProblem)?.message ?? error.localizedDescription
        NSApp.activate()
        alert.runModal()
    }
}

/// Theme files as text, in the same order as the built-in ones and docs/themes.md.
enum ThemeJSON {
    /// The order of the keys in each group (by the group's own key; "" = the top).
    private static let order: [String: [String]] = [
        "": ["name", "light", "palette", "colors", "terminal", "macos", "apps"],
        "palette": ["base", "crust", "surface", "overlay", "text", "red", "peach", "yellow", "green",
                    "sapphire", "blue", "lavender", "mauve"],
        "colors": ["background", "surface", "text", "subtext", "accent", "accent2", "swatches"],
        "terminal": ["background", "foreground", "cursor", "cursorText", "selectionBackground", "selectionForeground", "ansi"],
        "macos": ["accent", "tint", "appearance", "highlight", "iconStyle", "iconColor"],
        "apps": ["omnishell", "ghostty", "bat", "vscode", "neovim", "obsidian"],
        "vscode": ["themes", "extension", "openVSXExtension"],
        "neovim": ["colorscheme", "plugin", "pluginName"],
        "obsidian": ["name", "repo"],
    ]

    /// Pretty-printed JSON: groups on their own lines, lists of names on one line.
    static func text(_ json: [String: Any]) -> String { write(json, key: "", indent: "") + "\n" }

    private static func write(_ value: Any, key group: String, indent: String) -> String {
        switch value {
        case let object as [String: Any]:
            guard !object.isEmpty else { return "{}" }
            let inner = indent + "  "
            let known = order[group] ?? []
            let keys = object.keys.sorted { a, b in
                let x = known.firstIndex(of: a) ?? Int.max, y = known.firstIndex(of: b) ?? Int.max
                return x == y ? a < b : x < y // anything else after, A–Z
            }
            let lines = keys.map { "\(inner)\(string($0)): \(write(object[$0]!, key: $0, indent: inner))" }
            return "{\n" + lines.joined(separator: ",\n") + "\n\(indent)}"
        case let list as [Any]:
            return "[" + list.map { write($0, key: group, indent: indent) }.joined(separator: ", ") + "]"
        case let text as String:
            return string(text)
        case let number as NSNumber:
            // JSONSerialization gives true/false as NSNumber too.
            if CFGetTypeID(number) == CFBooleanGetTypeID() { return number.boolValue ? "true" : "false" }
            return number.stringValue
        default:
            return "null"
        }
    }

    private static func string(_ text: String) -> String {
        let data = (try? JSONEncoder().encode(text)) ?? Data("\"\"".utf8)
        return String(decoding: data, as: UTF8.self).replacingOccurrences(of: "\\/", with: "/")
    }

    /// A theme written out in full (for the macOS theme, which isn't a file).
    static func dictionary(from theme: ThemeDef) -> [String: Any] {
        let look = theme.look
        var colors: [String: Any] = ["background": theme.background, "surface": theme.surface, "text": theme.text,
                                     "accent": theme.accent, "accent2": theme.accent2, "swatches": theme.swatches]
        colors["subtext"] = theme.subtext
        let t = theme.terminal
        var apps: [String: Any] = ["omnishell": theme.omnishell, "bat": theme.bat]
        if !theme.ghostty.isEmpty { apps["ghostty"] = theme.ghostty }
        if !theme.vscode.isEmpty {
            var vscode: [String: Any] = ["themes": theme.vscode]
            vscode["extension"] = theme.vscodeExtension
            vscode["openVSXExtension"] = theme.vscodeOpenVSXExtension
            apps["vscode"] = vscode
        }
        var neovim: [String: Any] = ["colorscheme": theme.nvim]
        neovim["plugin"] = theme.nvimPlugin?.repo
        neovim["pluginName"] = theme.nvimPlugin?.name
        apps["neovim"] = neovim
        if let obsidian = theme.obsidian {
            var entry: [String: Any] = ["name": obsidian.name]
            entry["repo"] = obsidian.repo
            apps["obsidian"] = entry
        }
        return [
            "name": theme.name,
            "light": theme.light,
            "palette": Dictionary(uniqueKeysWithValues: theme.palette.named.map { ($0.name, $0.hex) }),
            "colors": colors,
            "terminal": ["background": t.background, "foreground": t.foreground, "cursor": t.cursor,
                         "cursorText": t.cursorText, "selectionBackground": t.selectionBackground,
                         "selectionForeground": t.selectionForeground, "ansi": t.palette],
            "macos": ["accent": look.accent?.name ?? "multicolor", "tint": theme.mac.tint, "appearance": look.mode.rawValue,
                      "highlight": look.highlight.setting, "iconStyle": look.iconStyle.name, "iconColor": look.iconColor.setting],
            "apps": apps,
        ]
    }
}
