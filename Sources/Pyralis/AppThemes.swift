// Theming other apps when you apply a theme. The work is split by kind of app:
//   • Terminals.swift     → Kitty, WezTerm, Alacritty
//   • TerminalTools.swift → Starship, fzf, bat, btop, eza, lazygit, tmux
//   • Editors.swift       → VS Code / VSCodium / Cursor, Neovim (and the first-start theme installs)
//   • Obsidian.swift      → Obsidian
// (Wallpaper, bar, borders, Ghostty, light/dark mode and macOS colours are in Applier.swift.)
// Everything only runs at the moment you apply a theme (or once on first start), never while idle.
// This file has the small helpers they share.

import AppKit

extension Applier {
    // MARK: Helpers

    /// Writes a file Pyralis owns. Returns true if the content changed.
    @discardableResult
    static func writeIfChanged(_ text: String, to url: URL) -> Bool {
        if (try? String(contentsOf: url, encoding: .utf8)) == text { return false }
        let isNew = !FileManager.default.fileExists(atPath: url.path)
        do {
            try text.write(to: url, atomically: true, encoding: .utf8)
            if isNew { Restore.noteCreated(url) } // wasn't there before Pyralis: Restore removes it
            return true
        } catch {
            NSLog("Pyralis: could not write \(url.path): \(error)")
            return false
        }
    }

    /// Where command-line tools get installed: Homebrew (Apple silicon and Intel), MacPorts, Nix,
    /// your own bin folders (pipx, cargo, mise…) and macOS itself. An app started from the Dock or at
    /// login doesn't get your shell's PATH, so Pyralis looks in these folders itself.
    private static let commandFolders = [
        "/opt/homebrew/bin", "/usr/local/bin", "/opt/local/bin",
        "~/.nix-profile/bin", "/etc/profiles/per-user/\(NSUserName())/bin", "/run/current-system/sw/bin",
        "~/.local/bin", "~/.cargo/bin", "~/.local/share/mise/shims", "~/bin", "/usr/bin",
    ].map { Paths.expand($0).path }

    /// The full path of a command-line tool, or nil if it isn't installed.
    static func commandPath(_ command: String) -> URL? {
        commandFolders.lazy.map { URL(fileURLWithPath: "\($0)/\(command)") }
            .first { FileManager.default.isExecutableFile(atPath: $0.path) }
    }

    static func isInstalled(_ command: String) -> Bool {
        commandPath(command) != nil
    }

    /// Apps are looked up by their bundle id too, so ones outside /Applications (Setapp, a folder of
    /// your own…) are found as well.
    private static let bundleIDs = [
        "Ghostty": "com.mitchellh.ghostty", "kitty": "net.kovidgoyal.kitty", "WezTerm": "com.github.wez.wezterm",
        "Alacritty": "org.alacritty", "Obsidian": "md.obsidian", "Zen": "app.zen-browser.zen",
        "Visual Studio Code": "com.microsoft.VSCode", "VSCodium": "com.vscodium", "Cursor": "com.todesktop.230313mzl4w4u92",
    ]

    /// Where an app is installed, or nil if it isn't (an app in the Bin or on a disk image doesn't count).
    static func appURL(_ name: String) -> URL? {
        let usual = ["/Applications/\(name).app", "~/Applications/\(name).app"].map(Paths.expand)
        if let found = usual.first(where: { FileManager.default.fileExists(atPath: $0.path) }) { return found }
        guard let id = bundleIDs[name], let found = NSWorkspace.shared.urlForApplication(withBundleIdentifier: id),
              !found.path.contains("/.Trash/"), !found.path.hasPrefix("/Volumes/") else { return nil }
        return found
    }

    static func appInstalled(_ name: String) -> Bool {
        appURL(name) != nil
    }

    private static var saidOnce: Set<String> = []

    /// For warnings that would otherwise be repeated on every theme change: each is logged once per run.
    static func logOnce(_ message: String) {
        guard saidOnce.insert(message).inserted else { return }
        NSLog("Pyralis: \(message)")
    }

    /// Adds `block` at the end of a config file (or creates the file with it) unless `marker` is already in it.
    @discardableResult
    static func addOnce(_ block: [String], marker: String, to file: URL, newFile: [String]? = nil) -> Bool {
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
}
