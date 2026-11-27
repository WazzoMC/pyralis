// Settings and memory, kept as small JSON files in ~/.config/pyralis/
//   config.json → things you can edit (wallpaper folder, theme folders, what to theme)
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

    static func expand(_ path: String) -> URL {
        URL(fileURLWithPath: (path as NSString).expandingTildeInPath)
    }
}

struct PyralisConfig: Codable {
    var wallpaperRoot = "~/Pictures/Wallpapers"
    /// Extra folders (inside wallpaperRoot) per theme, e.g. "catppuccin": ["catpuccin style"].
    /// Folders or files whose name contains the theme's name are picked up automatically too.
    var themeFolders: [String: [String]] = [:]
    var applyBar = true
    var applyBorders = true
    var applyGhostty = true

    init() {}

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        wallpaperRoot = try c.decodeIfPresent(String.self, forKey: .wallpaperRoot) ?? wallpaperRoot
        themeFolders = try c.decodeIfPresent([String: [String]].self, forKey: .themeFolders) ?? themeFolders
        applyBar = try c.decodeIfPresent(Bool.self, forKey: .applyBar) ?? applyBar
        applyBorders = try c.decodeIfPresent(Bool.self, forKey: .applyBorders) ?? applyBorders
        applyGhostty = try c.decodeIfPresent(Bool.self, forKey: .applyGhostty) ?? applyGhostty
    }
}

struct PyralisState: Codable {
    var theme = "catppuccin"
    var wallpapers: [String: String] = [:] // theme id → wallpaper path

    init() {}

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        theme = try c.decodeIfPresent(String.self, forKey: .theme) ?? theme
        wallpapers = try c.decodeIfPresent([String: String].self, forKey: .wallpapers) ?? wallpapers
    }
}

@MainActor
final class Store {
    private(set) var config = PyralisConfig()
    var state = PyralisState()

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
            var starter = PyralisConfig()
            starter.themeFolders = ["catppuccin": ["catpuccin style"], "everforest": ["everforest walls"]]
            config = starter
            write(starter, to: Paths.configFile)
        }
        if let data = try? Data(contentsOf: Paths.stateFile),
           let saved = try? JSONDecoder().decode(PyralisState.self, from: data) {
            state = saved
        }
    }

    /// Re-read config.json (called every time a picker opens, so edits apply without restarting).
    func reloadConfig() {
        guard let data = try? Data(contentsOf: Paths.configFile) else { return }
        do {
            config = try JSONDecoder().decode(PyralisConfig.self, from: data)
        } catch {
            NSLog("Pyralis: config.json has a mistake, keeping the previous settings (\(error))")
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
