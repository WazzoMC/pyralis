// Obsidian: a community theme per vault, installed on first start (or on demand) and chosen in
// the vault's appearance.json.

import Foundation

extension Applier {
    // MARK: Obsidian

    // Obsidian keeps everything per vault: themes in <vault>/.obsidian/themes/<name>/ (manifest.json +
    // theme.css) and the chosen one in <vault>/.obsidian/appearance.json ("cssTheme"). The list of
    // vaults is in Obsidian's own obsidian.json. Pyralis only adds theme folders that are missing
    // (never replaces or deletes one) and changes the theme settings, never your notes.

    private static let obsidianVaultList = Paths.home
        .appendingPathComponent("Library/Application Support/obsidian/obsidian.json")
    /// The theme most recently applied, so a slow download can't switch back to an older theme.
    private static var latestObsidianTheme = ""
    /// Theme downloads running right now (by name), so nothing is downloaded twice at once.
    private static var obsidianDownloads: Set<String> = []

    /// The .obsidian folder of every vault Obsidian knows about (empty if Obsidian isn't installed).
    static func obsidianVaults() -> [URL] {
        guard appInstalled("Obsidian"),
              let data = try? Data(contentsOf: obsidianVaultList),
              let list = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any],
              let vaults = list["vaults"] as? [String: [String: Any]] else { return [] }
        return vaults.values.compactMap { $0["path"] as? String }
            .map { URL(fileURLWithPath: $0).appendingPathComponent(".obsidian", isDirectory: true) }
            .filter { FileManager.default.fileExists(atPath: $0.path) }
    }

    /// The theme of the vault you used last ("" = Obsidian's own), for ThemeChanges.swift. nil without Obsidian.
    static func obsidianNow() -> String? {
        guard appInstalled("Obsidian"),
              let data = try? Data(contentsOf: obsidianVaultList),
              let list = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any],
              let vaults = list["vaults"] as? [String: [String: Any]] else { return nil }
        // The open one first, then the most recently opened ("ts").
        func rank(_ vault: [String: Any]) -> (Int, Double) { (vault["open"] as? Bool == true ? 1 : 0, vault["ts"] as? Double ?? 0) }
        let ordered = vaults.values.sorted { rank($0) > rank($1) }
        for vault in ordered {
            guard let path = vault["path"] as? String else { continue }
            let file = URL(fileURLWithPath: path).appendingPathComponent(".obsidian/appearance.json")
            guard let data = try? Data(contentsOf: file) else { continue }
            let settings = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any]
            return settings?["cssTheme"] as? String ?? ""
        }
        return nil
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
            guard let community = theme.obsidian else { // Obsidian's own theme: nothing to install
                setObsidianAppearance(theme, in: vault, config: config)
                continue
            }
            if isInstalled(community, in: vault) {
                setObsidianAppearance(theme, in: vault, config: config)
            } else {
                // Normally the first-start install already added it; if not, get it now and switch after.
                Task {
                    guard await installObsidianTheme(community, into: [vault]),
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
            for theme in Set(ThemeDef.all.filter(\.builtIn).compactMap(\.obsidian)) { // your own themes: when picked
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
        guard let repo = theme.repo else { // only in the vaults that have it already
            logOnce("the \(theme.name) Obsidian theme has no repo to download it from, so only vaults that have it use it")
            return false
        }
        guard obsidianDownloads.insert(theme.name).inserted else { return false }
        defer { obsidianDownloads.remove(theme.name) }
        NSLog("Pyralis: downloading the \(theme.name) Obsidian theme")
        var files: [String: Data] = [:]
        for file in ["manifest.json", "theme.css"] {
            guard let url = URL(string: "https://raw.githubusercontent.com/\(repo)/HEAD/\(file)"),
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
        settings["cssTheme"] = theme.obsidian?.name ?? "" // "" = Obsidian's own theme
        if theme.look.mode == .auto && config.applyAppearance {
            settings["theme"] = "system" // "Adapt to system", like the Mac on Auto
        } else if !(settings["theme"] as? String == "system" && config.applyAppearance) {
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
}
