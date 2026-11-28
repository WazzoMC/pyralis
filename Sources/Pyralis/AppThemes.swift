// Theming other apps when you apply a theme. The work is split by kind of app:
//   • Terminals.swift     → Kitty, WezTerm, Alacritty
//   • TerminalTools.swift → Starship, fzf, bat, btop, eza, lazygit, tmux
//   • Editors.swift       → VS Code / VSCodium / Cursor, Neovim (and the first-start theme installs)
//   • Obsidian.swift      → Obsidian
// (Wallpaper, bar, borders, Ghostty, light/dark mode and macOS colours are in Applier.swift.)
// Everything only runs at the moment you apply a theme (or once on first start), never while idle.
// This file has the small helpers they share.

import Foundation

extension Applier {
    // MARK: Helpers

    /// Writes a file Pyralis owns. Returns true if the content changed.
    @discardableResult
    static func writeIfChanged(_ text: String, to url: URL) -> Bool {
        if (try? String(contentsOf: url, encoding: .utf8)) == text { return false }
        do {
            try text.write(to: url, atomically: true, encoding: .utf8)
            return true
        } catch {
            NSLog("Pyralis: could not write \(url.path): \(error)")
            return false
        }
    }

    static func isInstalled(_ command: String) -> Bool {
        ["/opt/homebrew/bin", "/usr/local/bin", "/usr/bin"].contains {
            FileManager.default.isExecutableFile(atPath: "\($0)/\(command)")
        }
    }

    static func appInstalled(_ name: String) -> Bool {
        ["/Applications/\(name).app", "~/Applications/\(name).app"]
            .contains { FileManager.default.fileExists(atPath: Paths.expand($0).path) }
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
