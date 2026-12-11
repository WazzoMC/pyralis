// "Restore Mac to Before Pyralis…" (flame menu): puts back how everything was before Pyralis.
//   • files Pyralis created from nothing → removed (or moved aside, see below); listed in created-files.json
//   • every file Pyralis edited → its .pyralis-backup copy, which stays, so restoring works again later
//   • macOS colours, icon style, light/dark → macos-colors.pyralis-backup.json (Applier.swift)
//   • the wallpaper → original-wallpaper.pyralis-backup.json
// A settings file that may hold your own later edits is first saved as <file>.pyralis-before-restore.
// Not undone, on purpose: installed editor and Obsidian themes (just extra choices in those apps),
// the wallpaper folder (people's pictures are never touched) and Pyralis's own settings.

import AppKit

@MainActor
enum Restore {
    private static let files = FileManager.default
    private static let createdList = Paths.configDir.appendingPathComponent("created-files.json")
    private static let originalWallpaper = Paths.configDir.appendingPathComponent("original-wallpaper.pyralis-backup.json")
    private static let backupSuffix = ".pyralis-backup"
    private static let asideSuffix = ".pyralis-before-restore"

    // MARK: Remembering (while themes are applied)

    /// A file Pyralis just created because it wasn't there: restoring removes it again.
    static func noteCreated(_ url: URL) {
        var list = created()
        guard !list.contains(url.path) else { return }
        list.append(url.path)
        saveCreated(list)
    }

    /// Before Pyralis sets a wallpaper for the first time, the one you had is saved.
    static func rememberWallpaperOnce() {
        guard !files.fileExists(atPath: originalWallpaper.path),
              let screen = NSScreen.main, let url = NSWorkspace.shared.desktopImageURL(for: screen) else { return }
        let saved: [String: Any] = ["_note": "Your wallpaper before Pyralis changed it (flame › Restore Mac to Before Pyralis… puts it back).",
                                    "wallpaper": url.path]
        try? files.createDirectory(at: Paths.configDir, withIntermediateDirectories: true)
        if let data = try? JSONSerialization.data(withJSONObject: saved, options: [.prettyPrinted, .withoutEscapingSlashes]) {
            try? data.write(to: originalWallpaper, options: .atomic)
        }
    }

    private static func created() -> [String] {
        (try? Data(contentsOf: createdList)).flatMap { try? JSONDecoder().decode([String].self, from: $0) } ?? []
    }

    private static func saveCreated(_ list: [String]) {
        try? files.createDirectory(at: Paths.configDir, withIntermediateDirectories: true)
        if let data = try? JSONEncoder().encode(list) { try? data.write(to: createdList, options: .atomic) }
    }

    // MARK: Restoring

    /// Asks first, restores, then says what happened.
    static func confirmAndRun(store: Store) {
        let alert = NSAlert()
        alert.messageText = "Put your Mac back to how it was before Pyralis?"
        alert.informativeText = "This undoes everything Pyralis changed, not just one theme: your apps' settings, "
            + "macOS's colours, light/dark mode and your wallpaper go back to how they were before you used Pyralis. "
            + "(Just want the current theme back? Use Undo Changes in the flame menu instead.)\n\n"
            + "Your pictures and theme files stay. The backups stay too, so you can try themes again and come back "
            + "here any time. A settings file you changed by hand since is kept next to it as \(asideSuffix)."
        alert.addButton(withTitle: "Restore")
        alert.addButton(withTitle: "Cancel")
        NSApp.activate()
        guard alert.runModal() == .alertFirstButtonReturn else { return }
        let changed = run(store: store)
        let done = NSAlert()
        done.messageText = changed ? "Your Mac is back to how it was before Pyralis" : "Nothing to restore"
        done.informativeText = changed
            ? "Pick a theme any time to use Pyralis again. A few apps (tmux, btop, an open Neovim) show it the next time they start."
            : "Pyralis hasn't changed anything on this Mac yet."
        done.runModal()
    }

    /// Puts everything back. Returns false if there was nothing to restore.
    @discardableResult
    static func run(store: Store) -> Bool {
        var changed = false
        // 1. Files Pyralis created. First, because one of them may also have a backup Pyralis made later
        //    (of its own earlier content): that copy isn't yours, so it goes too.
        for path in created() where files.fileExists(atPath: path) {
            let url = URL(fileURLWithPath: path)
            if isPyralisOwn(url) { try? files.removeItem(at: url) } else { moveAside(url) }
            try? files.removeItem(atPath: path + backupSuffix)
            changed = true
        }
        saveCreated([])
        // 2. Files Pyralis edited: the backup goes back (and stays).
        for backup in backups() where restoreFile(from: backup) { changed = true }
        // 3. macOS: colours, icon style, light/dark, then the wallpaper.
        if Appearance.restoreColors() { changed = true }
        if let data = try? Data(contentsOf: originalWallpaper),
           let saved = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any],
           let path = saved["wallpaper"] as? String, files.fileExists(atPath: path) {
            Applier.setWallpaper(URL(fileURLWithPath: path), config: store.config)
            changed = true
        }
        // 4. Terminals that can reload show it straight away; the rest notice by themselves or at their next start.
        for app in NSRunningApplication.runningApplications(withBundleIdentifier: "com.mitchellh.ghostty") {
            kill(app.processIdentifier, SIGUSR2)
        }
        let kitty = Process()
        kitty.executableURL = URL(fileURLWithPath: "/usr/bin/pkill")
        kitty.arguments = ["-USR1", "-x", "kitty"]
        try? kitty.run()
        // 5. The colour files are gone (step 1): apps reading them fall back to their own colours, and your
        //    onThemeChange commands run once more so your scripts can do the same.
        Applier.colorAppsAfterRestore(config: store.config)
        Hooks.runAfterRestore(store.config.onThemeChange)

        store.state.restored = true
        store.saveState()
        NSLog("Pyralis: restored the original setup")
        return changed
    }

    /// Files only Pyralis writes (pyralis-theme.conf, its folder, …) can simply go. Shared ones, like a
    /// Ghostty config Pyralis started but you may have added to since, are moved aside instead.
    private static func isPyralisOwn(_ url: URL) -> Bool {
        url.lastPathComponent.lowercased().contains("pyralis") || url.path.hasPrefix(Paths.configDir.path + "/")
    }

    /// Keeps a copy of the file as it is now, then removes it.
    private static func moveAside(_ url: URL) {
        let aside = URL(fileURLWithPath: url.path + asideSuffix)
        try? files.removeItem(at: aside)
        try? files.moveItem(at: url, to: aside)
    }

    /// Copies a backup over its file. The file as it was is kept aside first, in case you edited it by hand.
    private static func restoreFile(from backup: URL) -> Bool {
        let file = URL(fileURLWithPath: String(backup.path.dropLast(backupSuffix.count)))
        guard let saved = try? Data(contentsOf: backup) else { return false }
        let current = try? Data(contentsOf: file)
        guard current != saved else { return false }
        if let current { try? current.write(to: URL(fileURLWithPath: file.path + asideSuffix)) }
        do {
            try saved.write(to: file) // not atomic, like editLines: OmniWM watches its files
            return true
        } catch {
            NSLog("Pyralis: could not restore \(file.path): \(error)")
            return false
        }
    }

    /// Every .pyralis-backup in the places Pyralis edits (also ones made by older versions).
    /// Only runs when you click Restore.
    private static func backups() -> [URL] {
        let home = Paths.home
        let support = home.appendingPathComponent("Library/Application Support", isDirectory: true)
        var folders: [(URL, depth: Int)] = [
            (home, 0), // ~/.tmux.conf, ~/.wezterm.lua, ~/.alacritty.toml
            (home.appendingPathComponent(".config", isDirectory: true), 4), // ghostty, kitty, omniwm/shell/<profile>, …
            (support.appendingPathComponent("com.mitchellh.ghostty", isDirectory: true), 0),
            (support.appendingPathComponent("Code/User", isDirectory: true), 0),
            (support.appendingPathComponent("VSCodium/User", isDirectory: true), 0),
            (support.appendingPathComponent("Cursor/User", isDirectory: true), 0),
            (support.appendingPathComponent("lazygit", isDirectory: true), 0),
            (support.appendingPathComponent("zen/Profiles", isDirectory: true), 1),
        ]
        folders += Applier.obsidianVaults().map { ($0, 0) }
        var found: [URL] = []
        // Symlinked folders are followed too (dotfiles repos often link ~/.config/<app> in); the depth
        // limit keeps a link loop from going round for ever.
        func look(in folder: URL, depth: Int) {
            guard let items = try? files.contentsOfDirectory(at: folder, includingPropertiesForKeys: [.isDirectoryKey]) else { return }
            for item in items {
                let isFolder = (try? item.resolvingSymlinksInPath().resourceValues(forKeys: [.isDirectoryKey]))?.isDirectory == true
                if isFolder {
                    if depth > 0 { look(in: item, depth: depth - 1) }
                } else if item.lastPathComponent.hasSuffix(backupSuffix) {
                    found.append(item)
                }
            }
        }
        for (folder, depth) in folders { look(in: folder, depth: depth) }
        return found
    }
}
