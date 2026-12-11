// Settings and memory, kept as small files in ~/.config/pyralis/
//   config.jsonc → things you can edit (wallpaper folder, what to theme, animations), JSON with
//                  comments: written and changed by ConfigFile.swift, so your own comments stay
//   state.json   → what Pyralis remembers (current theme, last wallpaper per theme)

import Foundation

enum Paths {
    static let home = FileManager.default.homeDirectoryForCurrentUser
    static let configDir = home.appendingPathComponent(".config/pyralis", isDirectory: true)
    static let configFile = configDir.appendingPathComponent("config.jsonc")
    /// Older versions kept the settings as plain JSON, without comments. Moved over once (`Store.load`).
    static let oldConfigFile = configDir.appendingPathComponent("config.json")
    static let stateFile = configDir.appendingPathComponent("state.json")
    static let thumbnails = home.appendingPathComponent("Library/Caches/Pyralis/thumbnails", isDirectory: true)
    static let omniwm = home.appendingPathComponent(".config/omniwm", isDirectory: true)
    static let ghosttyConfig = home.appendingPathComponent(".config/ghostty/config")
    /// fzf colours, rewritten on every theme change. Your shell points fzf at it with FZF_DEFAULT_OPTS_FILE.
    static let fzfColors = configDir.appendingPathComponent("fzf-colors")

    static func expand(_ path: String) -> URL {
        URL(fileURLWithPath: (path as NSString).expandingTildeInPath)
    }
}

struct PyralisConfig: Codable {
    /// The folder with one folder of wallpapers per theme (catppuccin/, tokyo-night/, …).
    static let defaultWallpaperRoot = "~/Pictures/pyralis-wallpapers"
    var wallpaperRoot = Self.defaultWallpaperRoot
    /// The flame icon in the menu bar (pickers, config file, launch at login, quit). Used the next time Pyralis starts.
    var showMenuBarIcon = true
    /// Shortcuts, like "option+b" or "hyper+b" (hyper = ctrl+option+cmd). "" = no shortcut. See Shortcuts.swift.
    /// Option+B by default (it was Hyper+B): most people have no Hyper key. Older configs keep what they had.
    var wallpaperShortcut = "option+b"
    var themeShortcut = "option+shift+b"
    /// Updates found by the automatic checks (start, waking up) download and install quietly, with no window.
    /// false: nothing pops up either; the flame menu shows "Update to …" until you choose to install it.
    var installUpdatesAutomatically = true
    var applyBar = true
    var applyBorders = true
    var applyGhostty = true
    /// Theme the terminal tools and editors too (each is skipped if it isn't installed).
    var applyKitty = true
    var applyWezTerm = true
    var applyAlacritty = true
    var applyStarship = true
    var applyFzf = true
    var applyBat = true
    var applyBtop = true
    var applyEza = true
    var applyLazygit = true
    var applyTmux = true
    var applyVSCode = true
    var applyNeovim = true
    var applyObsidian = true
    /// Zen browser's accent colour (shows up the next time Zen starts; spaces are never touched).
    /// Off by default: browser theming is small for now, so it's opt-in.
    var applyZen = false
    /// macOS accent colour, text highlight colour and icon, widget & folder colour (System Settings › Appearance).
    var applyMacColors = true
    /// Switch macOS to light mode for light themes (Rosé Pine, Kanagawa) and dark mode for the rest.
    var applyAppearance = true
    /// The theme's colours as files any app can read (~/.config/pyralis/colors/, ColorExports.swift).
    var applyColorExports = true
    /// `sketchybar --reload` when the colours change (if it's running), so a config that reads colors.sh follows.
    var applySketchyBar = true
    /// JankyBorders' active window border: the theme's accent → accent2 gradient, live (if it's running).
    /// (`applyBorders` is OmniWM's borders.)
    var applyJankyBorders = true
    /// Your own commands, run after every theme change and after Restore (Hooks.swift). Only from this file.
    var onThemeChange: [String] = []
    /// Show a picked wallpaper on every Space, like "Show on all Spaces" in System Settings.
    var wallpaperAllSpaces = true
    /// How much the picker blurs what's behind it (0 = no blur).
    var overlayBlur = 12
    /// Whether the picker darkens what's behind it. Off feels more built-in; on makes the cards pop more.
    var overlayDim = false
    /// How the picker opens: "pop" (grows in with a little spring), "fade" or "none".
    var pickerAnimation = "pop"
    /// How the pickers lay out their cards: "coverflow" (big cards, the side ones turned and stacked) or
    /// "strip" (minimal: a wall of tall, narrow, flat cards side by side, no names or outline).
    var pickerLayout = "coverflow"
    /// How round the picker cards' corners are, in points (0 = square), for each layout.
    var coverflowRoundness = Double(CarouselStyle.coverflow.defaultCornerRadius)
    var stripRoundness = Double(CarouselStyle.strip.defaultCornerRadius)
    /// Hide the key hints and folder tabs until you need them: the hints show when the mouse comes near
    /// the bottom, the tabs after ↑/↓ or when the mouse comes near them. Off by default, so new people
    /// see the keys.
    var minimalPicker = false
    /// The pickers' keys: each action with its keys (PickerKeys.swift). Arrows plus Vim's h/j/k/l by default.
    /// An action that's left out keeps its default keys.
    var pickerKeys = PickerKeys.defaults
    /// Wallpaper transition:
    ///   "shuffle"     → a random one of the three below, never the same twice in a row
    ///   "grow-left"   → circle from the left edge (0.8 s)
    ///   "grow-center" → circle from the middle, slower (1.25 s)
    ///   "wave"        → a wavy curtain falling from the top (1.1 s)
    ///   "circle"      → your own circle, using transitionFrom + transitionDuration
    ///   "none"        → instant
    var transition = "shuffle"
    /// For "circle": "left", "right", "top", "bottom", "center" or "cursor".
    var transitionFrom = "left"
    /// For "circle": how long it takes to cover the screen, in seconds.
    var transitionDuration = 0.8

    init() {}

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        wallpaperRoot = try c.decodeIfPresent(String.self, forKey: .wallpaperRoot) ?? wallpaperRoot
        showMenuBarIcon = try c.decodeIfPresent(Bool.self, forKey: .showMenuBarIcon) ?? showMenuBarIcon
        wallpaperShortcut = try c.decodeIfPresent(String.self, forKey: .wallpaperShortcut) ?? wallpaperShortcut
        themeShortcut = try c.decodeIfPresent(String.self, forKey: .themeShortcut) ?? themeShortcut
        installUpdatesAutomatically = try c.decodeIfPresent(Bool.self, forKey: .installUpdatesAutomatically)
            ?? installUpdatesAutomatically
        applyBar = try c.decodeIfPresent(Bool.self, forKey: .applyBar) ?? applyBar
        applyBorders = try c.decodeIfPresent(Bool.self, forKey: .applyBorders) ?? applyBorders
        applyGhostty = try c.decodeIfPresent(Bool.self, forKey: .applyGhostty) ?? applyGhostty
        applyKitty = try c.decodeIfPresent(Bool.self, forKey: .applyKitty) ?? applyKitty
        applyWezTerm = try c.decodeIfPresent(Bool.self, forKey: .applyWezTerm) ?? applyWezTerm
        applyAlacritty = try c.decodeIfPresent(Bool.self, forKey: .applyAlacritty) ?? applyAlacritty
        applyStarship = try c.decodeIfPresent(Bool.self, forKey: .applyStarship) ?? applyStarship
        applyFzf = try c.decodeIfPresent(Bool.self, forKey: .applyFzf) ?? applyFzf
        applyBat = try c.decodeIfPresent(Bool.self, forKey: .applyBat) ?? applyBat
        applyBtop = try c.decodeIfPresent(Bool.self, forKey: .applyBtop) ?? applyBtop
        applyEza = try c.decodeIfPresent(Bool.self, forKey: .applyEza) ?? applyEza
        applyLazygit = try c.decodeIfPresent(Bool.self, forKey: .applyLazygit) ?? applyLazygit
        applyTmux = try c.decodeIfPresent(Bool.self, forKey: .applyTmux) ?? applyTmux
        applyVSCode = try c.decodeIfPresent(Bool.self, forKey: .applyVSCode) ?? applyVSCode
        applyNeovim = try c.decodeIfPresent(Bool.self, forKey: .applyNeovim) ?? applyNeovim
        applyObsidian = try c.decodeIfPresent(Bool.self, forKey: .applyObsidian) ?? applyObsidian
        applyZen = try c.decodeIfPresent(Bool.self, forKey: .applyZen) ?? applyZen
        applyMacColors = try c.decodeIfPresent(Bool.self, forKey: .applyMacColors) ?? applyMacColors
        applyAppearance = try c.decodeIfPresent(Bool.self, forKey: .applyAppearance) ?? applyAppearance
        applyColorExports = try c.decodeIfPresent(Bool.self, forKey: .applyColorExports) ?? applyColorExports
        applySketchyBar = try c.decodeIfPresent(Bool.self, forKey: .applySketchyBar) ?? applySketchyBar
        applyJankyBorders = try c.decodeIfPresent(Bool.self, forKey: .applyJankyBorders) ?? applyJankyBorders
        onThemeChange = try c.decodeIfPresent([String].self, forKey: .onThemeChange) ?? onThemeChange
        wallpaperAllSpaces = try c.decodeIfPresent(Bool.self, forKey: .wallpaperAllSpaces) ?? wallpaperAllSpaces
        overlayBlur = try c.decodeIfPresent(Int.self, forKey: .overlayBlur) ?? overlayBlur
        overlayDim = try c.decodeIfPresent(Bool.self, forKey: .overlayDim) ?? overlayDim
        pickerAnimation = try c.decodeIfPresent(String.self, forKey: .pickerAnimation) ?? pickerAnimation
        pickerLayout = try c.decodeIfPresent(String.self, forKey: .pickerLayout) ?? pickerLayout
        coverflowRoundness = try c.decodeIfPresent(Double.self, forKey: .coverflowRoundness) ?? coverflowRoundness
        stripRoundness = try c.decodeIfPresent(Double.self, forKey: .stripRoundness) ?? stripRoundness
        minimalPicker = try c.decodeIfPresent(Bool.self, forKey: .minimalPicker) ?? minimalPicker
        pickerKeys = try c.decodeIfPresent([String: PickerKeys.Keys].self, forKey: .pickerKeys) ?? pickerKeys
        transition = try c.decodeIfPresent(String.self, forKey: .transition) ?? transition
        transitionFrom = try c.decodeIfPresent(String.self, forKey: .transitionFrom) ?? transitionFrom
        transitionDuration = try c.decodeIfPresent(Double.self, forKey: .transitionDuration) ?? transitionDuration
    }
}

struct PyralisState: Codable {
    var theme = "catppuccin"
    var wallpapers: [String: String] = [:] // theme id → wallpaper path
    var starterWallpapers = false          // true once the starter wallpapers are installed
    var starterThemes: [String] = []       // built-in themes the starter set was added for (or that had pictures already)
    var editorThemes: [String] = []        // editors that already got every theme installed ("VSCodium", …)
    var welcomeShown = false               // true once the welcome window was closed
    var dontOfferMove = false              // "Don't ask again" on "Move Pyralis to Applications?"
    var restored = false                   // true after Restore Mac to Before Pyralis, until a theme is applied again

    /// The built-in themes before 1.3 (the ones the old one-time starter download was for).
    static let themesBefore1_3 = ["catppuccin", "dracula", "everforest", "gruvbox", "kanagawa",
                                  "monolith", "nord", "rose-pine", "tokyo-night"]

    init() {}

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        theme = try c.decodeIfPresent(String.self, forKey: .theme) ?? theme
        wallpapers = try c.decodeIfPresent([String: String].self, forKey: .wallpapers) ?? wallpapers
        starterWallpapers = try c.decodeIfPresent(Bool.self, forKey: .starterWallpapers) ?? starterWallpapers
        // Versions before 1.3.1 only remembered "downloaded once": that covered these 9 themes. Counting them
        // as done means a starter picture you deleted from one of them never comes back.
        starterThemes = try c.decodeIfPresent([String].self, forKey: .starterThemes)
            ?? (starterWallpapers ? PyralisState.themesBefore1_3 : [])
        editorThemes = try c.decodeIfPresent([String].self, forKey: .editorThemes) ?? editorThemes
        welcomeShown = try c.decodeIfPresent(Bool.self, forKey: .welcomeShown) ?? welcomeShown
        dontOfferMove = try c.decodeIfPresent(Bool.self, forKey: .dontOfferMove) ?? dontOfferMove
        restored = try c.decodeIfPresent(Bool.self, forKey: .restored) ?? restored
    }
}

@MainActor
final class Store {
    private(set) var config = PyralisConfig()
    var state = PyralisState()

    /// Called after config.jsonc was read again (so changed shortcuts can be registered).
    var onConfigReload: (() -> Void)?

    /// What's wrong with config.jsonc right now, in plain words, or nil. The flame menu and the
    /// picker show it, because most people never look at the log.
    private(set) var configProblem: String?
    /// Shortcuts that didn't work (a typo, or another app already uses them), shown the same way.
    var shortcutProblems: [String] = []

    /// Everything that's wrong right now: config.jsonc, the shortcuts, your own theme files.
    var problems: [String] { [configProblem].compactMap { $0 } + shortcutProblems + Hooks.problems + ThemeLibrary.problems
        + PickerKeys(config.pickerKeys).problems }

    var theme: ThemeDef { ThemeDef.named(state.theme) }
    var wallpaperRoot: URL { Paths.expand(config.wallpaperRoot) }

    func load() {
        // Coming from the old "Prism" name? Bring its settings along once.
        let oldConfigDir = Paths.home.appendingPathComponent(".config/prism", isDirectory: true)
        if !FileManager.default.fileExists(atPath: Paths.configDir.path),
           FileManager.default.fileExists(atPath: oldConfigDir.path) {
            try? FileManager.default.copyItem(at: oldConfigDir, to: Paths.configDir)
        }
        try? FileManager.default.createDirectory(at: Paths.configDir, withIntermediateDirectories: true)
        moveToCommentedConfig()
        if FileManager.default.fileExists(atPath: Paths.configFile.path) {
            reloadConfig()
        } else {
            ThemeLibrary.reload()
            config = PyralisConfig()
            writeConfig(ConfigFile.render([:]))
        }
        if let data = try? Data(contentsOf: Paths.stateFile),
           let saved = try? JSONDecoder().decode(PyralisState.self, from: data) {
            state = saved
        }
    }

    /// From config.json (plain JSON, older versions) to config.jsonc, once: your values go into the new file,
    /// with a note above every setting. A config.json with a mistake is copied over as it is, so the
    /// warning shows and nothing you wrote is lost. The old file stays, as config.json.old.
    private func moveToCommentedConfig() {
        let files = FileManager.default
        guard !files.fileExists(atPath: Paths.configFile.path),
              let old = try? String(contentsOf: Paths.oldConfigFile, encoding: .utf8) else { return }
        writeConfig(ConfigFile.values(in: old).map { ConfigFile.render($0) } ?? old)
        let kept = Paths.configDir.appendingPathComponent("config.json.old")
        try? files.removeItem(at: kept)
        try? files.moveItem(at: Paths.oldConfigFile, to: kept)
        NSLog("Pyralis: settings moved to config.jsonc (the old file is config.json.old)")
    }

    /// Re-read config.jsonc and the theme files (called every time a picker or the flame menu opens, so
    /// edits apply without restarting).
    func reloadConfig() {
        ThemeLibrary.reload()
        guard let data = try? Data(contentsOf: Paths.configFile) else { return }
        do {
            config = try Self.decode(data)
            configProblem = nil
            addMissingSettings(to: String(decoding: data, as: UTF8.self))
            onConfigReload?()
        } catch {
            let problem = Self.describe(error)
            if problem != configProblem { // log it once, not every time a menu or picker opens
                NSLog("Pyralis: \(problem), keeping the previous settings (\(error))")
            }
            configProblem = problem
        }
    }

    /// A JSON or type mistake in config.jsonc, the way you'd explain it to someone.
    private static func describe(_ error: Error) -> String {
        switch error {
        case DecodingError.typeMismatch(let type, let context):
            if context.codingPath.first?.stringValue == "pickerKeys" {
                let action = context.codingPath.dropFirst().first?.stringValue
                return "In config.jsonc, pickerKeys\(action.map { " › \($0)" } ?? "") should be "
                    + (action == nil ? "a group in { }" : "a list of keys, like [\"left\", \"h\"]")
            }
            let key = context.codingPath.last?.stringValue ?? "a setting"
            let wanted = type == Bool.self ? "true or false"
                : type == String.self ? "text in \"quotes\""
                : "\(type)".hasPrefix("Array") ? "a list in [ ], like [\"command one\", \"command two\"]"
                : "a number"
            return "In config.jsonc, \"\(key)\" should be \(wanted)"
        case DecodingError.dataCorrupted(let context):
            // The JSON reader says where: "… around line 12, column 3."
            let details = (context.underlyingError as NSError?)?.userInfo[NSDebugDescriptionErrorKey] as? String ?? ""
            if let range = details.range(of: #"line \d+"#, options: .regularExpression) {
                return "config.jsonc has a typo around \(details[range])"
            }
            return "config.jsonc has a typo"
        default:
            return "config.jsonc couldn't be read"
        }
    }

    /// Settings added in newer versions get written into an older config.jsonc with their default
    /// value and note, so every option is visible and easy to change. Everything else in the file
    /// (your values, comments, settings Pyralis doesn't know) stays exactly as it is.
    private func addMissingSettings(to text: String) {
        guard let settings = ConfigFile.values(in: text) else { return }
        let defaults = ConfigFile.defaults
        let missing = defaults.keys.filter { settings[$0] == nil }.sorted()
        guard !missing.isEmpty else { return }
        var updated = text
        for key in missing {
            guard let next = ConfigFile.set(key, to: defaults[key]!, in: updated) else { return }
            updated = next
        }
        writeConfig(updated)
        NSLog("Pyralis: added new settings to config.jsonc: \(missing.joined(separator: ", "))")
    }

    /// Changes settings from inside Pyralis (the welcome window, the shortcut recorder) and saves them to
    /// config.jsonc, one value at a time, so your comments and layout stay. Starts from the file as it is
    /// right now and writes only the settings `change` touched, so an edit you made by hand since the last
    /// reload stays. Does nothing (and returns false) if the file has a mistake, so a file you're in the
    /// middle of editing is never replaced.
    @discardableResult
    func updateConfig(_ change: (inout PyralisConfig) -> Void) -> Bool {
        guard let text = try? String(contentsOf: Paths.configFile, encoding: .utf8) else {
            var updated = PyralisConfig() // no file (deleted?): a fresh one with this change
            change(&updated)
            guard let values = Self.values(of: updated) else { return false }
            writeConfig(ConfigFile.render(values))
            config = updated
            return true
        }
        guard let current = try? Self.decode(Data(text.utf8)) else {
            NSLog("Pyralis: config.jsonc has a mistake, not saving the new settings")
            return false
        }
        var updated = current
        change(&updated)
        guard let before = Self.values(of: current), let after = Self.values(of: updated) else { return false }
        var changed = text
        for key in after.keys.sorted() where before[key].map({ ConfigFile.json($0) }) != ConfigFile.json(after[key]!) {
            guard let next = ConfigFile.set(key, to: after[key]!, in: changed) else {
                NSLog("Pyralis: couldn't find where to put \(key) in config.jsonc, not saving")
                return false
            }
            changed = next
        }
        if changed != text { writeConfig(changed) }
        config = updated // with your hand edits too
        configProblem = nil
        return true
    }

    /// config.jsonc's text → settings. Comments, and a comma after the last setting, are fine.
    private static func decode(_ data: Data) throws -> PyralisConfig {
        let decoder = JSONDecoder()
        decoder.allowsJSON5 = true
        return try decoder.decode(PyralisConfig.self, from: data)
    }

    /// Every setting as a plain value ("option+b", true, 12), the way config.jsonc holds it.
    private static func values(of config: PyralisConfig) -> [String: Any]? {
        guard let data = try? JSONEncoder().encode(config) else { return nil }
        return (try? JSONSerialization.jsonObject(with: data)) as? [String: Any]
    }

    private func writeConfig(_ text: String) {
        try? text.write(to: Paths.configFile, atomically: true, encoding: .utf8)
    }

    func saveState() {
        write(state, to: Paths.stateFile)
    }

    private func write<T: Encodable>(_ value: T, to url: URL) {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        if let data = try? encoder.encode(value) {
            try? data.write(to: url, options: .atomic)
        }
    }
}
