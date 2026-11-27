// Applying a theme or wallpaper to the rest of the rice.
//   • Wallpaper → every screen
//   • Bar       → `theme = "..."` in your OmniShell profile's shell.toml
//   • Borders   → OmniWM border gradient colours in settings.toml
//   • Ghostty   → `theme = ...` line in ~/.config/ghostty/config, then a live reload
// Before the first change to any file, a copy is saved next to it as <file>.pyralis-backup.

import AppKit

@MainActor
enum Applier {
    /// Sets the wallpaper with the circle-reveal transition (unless it's turned off,
    /// "Reduce motion" is on, or that picture is already the wallpaper).
    static func setWallpaper(_ url: URL, config: PyralisConfig) {
        let current = NSScreen.screens.compactMap { NSWorkspace.shared.desktopImageURL(for: $0)?.standardizedFileURL }
        let alreadySet = !current.isEmpty && current.allSatisfy { $0 == url.standardizedFileURL }
        guard !alreadySet, !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion,
              let style = WallpaperTransition.style(for: config) else {
            return setWallpaperNow(url)
        }
        WallpaperTransition.play(url, style: style) {
            setWallpaperNow(url)
        }
    }

    private static func setWallpaperNow(_ url: URL) {
        let options: [NSWorkspace.DesktopImageOptionKey: Any] = [
            .imageScaling: NSImageScaling.scaleProportionallyUpOrDown.rawValue,
            .allowClipping: true,
        ]
        for screen in NSScreen.screens {
            do {
                try NSWorkspace.shared.setDesktopImageURL(url, for: screen, options: options)
            } catch {
                NSLog("Pyralis: could not set wallpaper: \(error)")
            }
        }
    }

    static func apply(_ theme: ThemeDef, config: PyralisConfig) {
        if config.applyBar { setBarTheme(theme) }
        if config.applyBorders { setBorders(theme) }
        if config.applyGhostty { setGhostty(theme) }
    }

    // MARK: Bar (OmniShell)

    private static func shellProfileDirectory() -> URL {
        let shell = Paths.omniwm.appendingPathComponent("shell", isDirectory: true)
        var profile = "mocha"
        if let text = try? String(contentsOf: shell.appendingPathComponent("shell.toml"), encoding: .utf8) {
            for line in text.components(separatedBy: "\n") {
                let trimmed = line.trimmingCharacters(in: .whitespaces)
                if trimmed.hasPrefix("[") { break }
                if isKey(trimmed, "profile"), let value = quotedValue(trimmed) {
                    profile = value
                    break
                }
            }
        }
        return shell.appendingPathComponent(profile, isDirectory: true)
    }

    private static func setBarTheme(_ theme: ThemeDef) {
        let file = shellProfileDirectory().appendingPathComponent("shell.toml")
        editLines(of: file) { lines in
            var out = lines
            for (index, line) in lines.enumerated() {
                let trimmed = line.trimmingCharacters(in: .whitespaces)
                if trimmed.hasPrefix("[") { break } // only top-level keys
                if isKey(trimmed, "theme") {
                    out[index] = "theme = \"\(theme.id)\""
                    break
                }
            }
            return out
        }
    }

    // MARK: Window borders (OmniWM)

    private static func setBorders(_ theme: ThemeDef) {
        let start = rgbComponents(theme.accent)
        let end = rgbComponents(theme.accent2)
        editLines(of: Paths.omniwm.appendingPathComponent("settings.toml")) { lines in
            var out = lines
            var section = ""
            for (index, line) in lines.enumerated() {
                let trimmed = line.trimmingCharacters(in: .whitespaces)
                if trimmed.hasPrefix("[") {
                    section = trimmed
                    continue
                }
                let colour: (red: Double, green: Double, blue: Double)
                switch section {
                case "[borders.color]", "[borders.gradient.start]": colour = start
                case "[borders.gradient.end]": colour = end
                default: continue
                }
                if isKey(trimmed, "red") {
                    out[index] = "red = " + number(colour.red)
                } else if isKey(trimmed, "green") {
                    out[index] = "green = " + number(colour.green)
                } else if isKey(trimmed, "blue") {
                    out[index] = "blue = " + number(colour.blue)
                }
            }
            return out
        }
    }

    // MARK: Ghostty

    private static func ghosttyThemeName(for theme: ThemeDef) -> String? {
        let folders = [
            URL(fileURLWithPath: "/Applications/Ghostty.app/Contents/Resources/ghostty/themes"),
            Paths.home.appendingPathComponent("Applications/Ghostty.app/Contents/Resources/ghostty/themes"),
            Paths.home.appendingPathComponent(".config/ghostty/themes"),
        ]
        for name in theme.ghostty {
            for folder in folders where FileManager.default.fileExists(atPath: folder.appendingPathComponent(name).path) {
                return name
            }
        }
        return nil
    }

    private static func setGhostty(_ theme: ThemeDef) {
        guard let name = ghosttyThemeName(for: theme) else {
            NSLog("Pyralis: no matching Ghostty theme for \(theme.name), leaving Ghostty as it is")
            return
        }
        let changed = editLines(of: Paths.ghosttyConfig) { lines in
            var out = lines
            if let index = lines.firstIndex(where: { isKey($0.trimmingCharacters(in: .whitespaces), "theme") }) {
                out[index] = "theme = \(name)"
            } else {
                out.insert("theme = \(name)", at: 0)
            }
            return out
        }
        guard changed else { return }
        // Ghostty reloads its config when it receives SIGUSR2 (same as Cmd+Shift+,).
        for app in NSRunningApplication.runningApplications(withBundleIdentifier: "com.mitchellh.ghostty") {
            kill(app.processIdentifier, SIGUSR2)
        }
    }

    // MARK: Helpers

    /// Rewrites a text file line by line. Keeps one backup of the original. Returns true if the file changed.
    @discardableResult
    private static func editLines(of url: URL, _ transform: ([String]) -> [String]) -> Bool {
        guard let text = try? String(contentsOf: url, encoding: .utf8) else { return false }
        let lines = text.components(separatedBy: "\n")
        let edited = transform(lines)
        guard edited != lines else { return false }
        let backup = URL(fileURLWithPath: url.path + ".pyralis-backup")
        if !FileManager.default.fileExists(atPath: backup.path) {
            try? text.write(to: backup, atomically: true, encoding: .utf8)
        }
        do {
            // Not atomic on purpose: OmniWM watches these files and reloads when they change.
            try edited.joined(separator: "\n").write(to: url, atomically: false, encoding: .utf8)
            return true
        } catch {
            NSLog("Pyralis: could not write \(url.path): \(error)")
            return false
        }
    }

    private static func isKey(_ trimmedLine: String, _ key: String) -> Bool {
        guard trimmedLine.hasPrefix(key) else { return false }
        let rest = trimmedLine.dropFirst(key.count).drop { $0 == " " || $0 == "\t" }
        return rest.hasPrefix("=")
    }

    private static func quotedValue(_ line: String) -> String? {
        guard let first = line.firstIndex(of: "\""), let last = line.lastIndex(of: "\""), first < last else { return nil }
        return String(line[line.index(after: first)..<last])
    }

    private static func number(_ value: Double) -> String {
        String(format: "%.3f", value)
    }
}
