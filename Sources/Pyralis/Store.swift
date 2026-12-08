// Settings and memory, kept as small JSON files in ~/.config/pyralis/
//   config.json → things you can edit (wallpaper folder, what to theme, animations)
//   state.json  → what Pyralis remembers (current theme, last wallpaper per theme)

import Foundation

enum Paths {
    static let home = FileManager.default.homeDirectoryForCurrentUser
    static let configDir = home.appendingPathComponent(".config/pyralis", isDirectory: true)
    static let configFile = configDir.appendingPathComponent("config.json")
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
    /// Show a picked wallpaper on every Space, like "Show on all Spaces" in System Settings.
    var wallpaperAllSpaces = true
    /// How much the picker blurs what's behind it (0 = no blur).
    var overlayBlur = 12
    /// Whether the picker darkens what's behind it. Off feels more built-in; on makes the cards pop more.
    var overlayDim = false
    /// How the picker opens: "pop" (grows in with a little spring), "fade" or "none".
    var pickerAnimation = "pop"
    /// Hide the key hints and folder tabs until you need them: the hints show when the mouse comes near
    /// the bottom, the tabs after ↑/↓ or when the mouse comes near them. Off by default, so new people
    /// see the keys.
    var minimalPicker = false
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
        wallpaperAllSpaces = try c.decodeIfPresent(Bool.self, forKey: .wallpaperAllSpaces) ?? wallpaperAllSpaces
        overlayBlur = try c.decodeIfPresent(Int.self, forKey: .overlayBlur) ?? overlayBlur
        overlayDim = try c.decodeIfPresent(Bool.self, forKey: .overlayDim) ?? overlayDim
        pickerAnimation = try c.decodeIfPresent(String.self, forKey: .pickerAnimation) ?? pickerAnimation
        minimalPicker = try c.decodeIfPresent(Bool.self, forKey: .minimalPicker) ?? minimalPicker
        transition = try c.decodeIfPresent(String.self, forKey: .transition) ?? transition
        transitionFrom = try c.decodeIfPresent(String.self, forKey: .transitionFrom) ?? transitionFrom
        transitionDuration = try c.decodeIfPresent(Double.self, forKey: .transitionDuration) ?? transitionDuration
    }
}

struct PyralisState: Codable {
    var theme = "catppuccin"
    var wallpapers: [String: String] = [:] // theme id → wallpaper path
    var starterWallpapers = false          // true once the starter wallpapers are installed
    var editorThemes: [String] = []        // editors that already got every theme installed ("VSCodium", …)
    var welcomeShown = false               // true once the welcome window was closed
    var dontOfferMove = false              // "Don't ask again" on "Move Pyralis to Applications?"
    var restored = false                   // true after Restore Original Setup, until a theme is applied again

    init() {}

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        theme = try c.decodeIfPresent(String.self, forKey: .theme) ?? theme
        wallpapers = try c.decodeIfPresent([String: String].self, forKey: .wallpapers) ?? wallpapers
        starterWallpapers = try c.decodeIfPresent(Bool.self, forKey: .starterWallpapers) ?? starterWallpapers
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

    /// Called after config.json was read again (so changed shortcuts can be registered).
    var onConfigReload: (() -> Void)?

    /// What's wrong with config.json right now, in plain words, or nil. The flame menu and the
    /// picker show it, because most people never look at the log.
    private(set) var configProblem: String?
    /// Shortcuts that didn't work (a typo, or another app already uses them), shown the same way.
    var shortcutProblems: [String] = []

    /// Everything that's wrong right now: config.json, the shortcuts, your own theme files.
    var problems: [String] { [configProblem].compactMap { $0 } + shortcutProblems + ThemeLibrary.problems }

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
        if FileManager.default.fileExists(atPath: Paths.configFile.path) {
            reloadConfig()
        } else {
            ThemeLibrary.reload()
            config = PyralisConfig()
            write(config, to: Paths.configFile)
        }
        if let data = try? Data(contentsOf: Paths.stateFile),
           let saved = try? JSONDecoder().decode(PyralisState.self, from: data) {
            state = saved
        }
    }

    /// Re-read config.json and the theme files (called every time a picker or the flame menu opens, so
    /// edits apply without restarting).
    func reloadConfig() {
        ThemeLibrary.reload()
        guard let data = try? Data(contentsOf: Paths.configFile) else { return }
        do {
            config = try JSONDecoder().decode(PyralisConfig.self, from: data)
            configProblem = nil
            addMissingSettings(to: data)
            onConfigReload?()
        } catch {
            let problem = Self.describe(error)
            if problem != configProblem { // log it once, not every time a menu or picker opens
                NSLog("Pyralis: \(problem), keeping the previous settings (\(error))")
            }
            configProblem = problem
        }
    }

    /// A JSON or type mistake in config.json, the way you'd explain it to someone.
    private static func describe(_ error: Error) -> String {
        switch error {
        case DecodingError.typeMismatch(let type, let context):
            let key = context.codingPath.last?.stringValue ?? "a setting"
            let wanted = type == Bool.self ? "true or false"
                : type == String.self ? "text in \"quotes\""
                : "a number"
            return "In config.json, \"\(key)\" should be \(wanted)"
        case DecodingError.dataCorrupted(let context):
            // The JSON reader says where: "… around line 12, column 3."
            let details = (context.underlyingError as NSError?)?.userInfo[NSDebugDescriptionErrorKey] as? String ?? ""
            if let range = details.range(of: #"line \d+"#, options: .regularExpression) {
                return "config.json has a typo around \(details[range])"
            }
            return "config.json has a typo"
        default:
            return "config.json couldn't be read"
        }
    }

    /// Settings added in newer versions get written into an older config.json with their
    /// default values, so every option is visible and easy to change. Your own values and any
    /// keys Pyralis doesn't know are left exactly as they are.
    private func addMissingSettings(to data: Data) {
        guard var settings = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any],
              let defaultsData = try? JSONEncoder().encode(PyralisConfig()),
              let defaults = (try? JSONSerialization.jsonObject(with: defaultsData)) as? [String: Any] else { return }
        let missing = defaults.keys.filter { settings[$0] == nil }.sorted()
        guard !missing.isEmpty else { return }
        for key in missing { settings[key] = defaults[key] }
        writeSettings(settings)
        NSLog("Pyralis: added new settings to config.json: \(missing.joined(separator: ", "))")
    }

    /// Changes settings from inside Pyralis (the welcome window, the shortcut recorder) and saves them to
    /// config.json. Keys Pyralis doesn't know are kept. Does nothing (and returns false) if config.json has
    /// a mistake, so a file you're in the middle of editing is never replaced.
    @discardableResult
    func updateConfig(_ change: (inout PyralisConfig) -> Void) -> Bool {
        var updated = config
        change(&updated)
        var settings: [String: Any] = [:]
        if let data = try? Data(contentsOf: Paths.configFile) {
            guard let existing = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] else {
                NSLog("Pyralis: config.json has a mistake, not saving the new settings")
                return false
            }
            settings = existing
        }
        guard let data = try? JSONEncoder().encode(updated),
              let known = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] else { return false }
        settings.merge(known) { _, new in new }
        config = updated
        writeSettings(settings)
        return true
    }

    private func writeSettings(_ settings: [String: Any]) {
        guard let data = try? JSONSerialization.data(withJSONObject: Self.tidyNumbers(settings),
                                                     options: [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]) else { return }
        try? data.write(to: Paths.configFile, options: .atomic)
    }

    /// Writes decimals the way people type them ("0.8", not "0.80000000000000004").
    private static func tidyNumbers(_ value: Any) -> Any {
        switch value {
        case let dictionary as [String: Any]:
            return dictionary.mapValues(tidyNumbers)
        case let array as [Any]:
            return array.map(tidyNumbers)
        case let number as NSNumber where CFGetTypeID(number) == CFNumberGetTypeID() && CFNumberIsFloatType(number):
            return NSDecimalNumber(string: "\(number.doubleValue)")
        default:
            return value
        }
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
