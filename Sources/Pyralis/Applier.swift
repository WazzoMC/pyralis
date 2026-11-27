// Applying a theme or wallpaper to the rest of the rice.
//   • Wallpaper → every screen
//   • Bar       → `theme = "..."` in your OmniShell profile's shell.toml
//   • Borders   → OmniWM border gradient colours in settings.toml
//   • Ghostty   → `theme = ...` line in ~/.config/ghostty/config, then a live reload
//   • Starship, fzf, bat, btop, VS Code → see AppThemes.swift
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
            setWallpaperNow(url)
            if config.wallpaperAllSpaces { showOnAllSpaces(url) }
            return
        }
        WallpaperTransition.play(url, style: style) {
            setWallpaperNow(url)
            // True when the wallpaper process restarted, so the transition stays up a bit longer
            // and hides the desktop redrawing.
            return config.wallpaperAllSpaces && showOnAllSpaces(url)
        }
    }

    // MARK: Wallpaper on all Spaces

    private static let wallpaperStore = Paths.home
        .appendingPathComponent("Library/Application Support/com.apple.wallpaper/Store/Index.plist")

    /// Apple's wallpaper function only changes the current Space, so any other Space that has its own
    /// wallpaper saved keeps showing the old one. This points every Space (and every display) at the
    /// new picture in macOS's wallpaper settings, then restarts WallpaperAgent (the process that draws
    /// the desktop) so it reloads them. Nothing happens if everything already matches.
    /// Returns true if WallpaperAgent was restarted.
    @discardableResult
    static func showOnAllSpaces(_ url: URL) -> Bool {
        guard let data = try? Data(contentsOf: wallpaperStore),
              var store = (try? PropertyListSerialization.propertyList(from: data, format: nil)) as? [String: Any],
              let configuration = try? PropertyListSerialization.data(
                  fromPropertyList: ["type": "imageFile", "url": ["relative": url.absoluteString]],
                  format: .binary, options: 0) else { return false }
        let target = url.standardizedFileURL.path
        let choice: [String: Any] = ["Configuration": configuration, "Files": [Any](),
                                     "Provider": "com.apple.wallpaper.choice.image"]
        var changed = false

        /// Points one entry's desktop picture at the new wallpaper (screen saver settings are left alone).
        func update(_ value: Any?) -> Any? {
            guard var entry = value as? [String: Any],
                  var desktop = entry["Desktop"] as? [String: Any],
                  var content = desktop["Content"] as? [String: Any] else { return value }
            if imagePath(in: content) == target { return entry }
            content["Choices"] = [choice]
            content["Shuffle"] = "$null"
            desktop["Content"] = content
            desktop["LastSet"] = Date()
            entry["Desktop"] = desktop
            changed = true
            return entry
        }

        // "Displays" = per screen on all Spaces; "Spaces" = a Space's own wallpaper, which wins over it.
        if var displays = store["Displays"] as? [String: Any] {
            for key in displays.keys { displays[key] = update(displays[key]) }
            store["Displays"] = displays
        }
        if var spaces = store["Spaces"] as? [String: Any] {
            for key in spaces.keys {
                guard var space = spaces[key] as? [String: Any] else { continue }
                space["Default"] = update(space["Default"])
                if var displays = space["Displays"] as? [String: Any] {
                    for display in displays.keys { displays[display] = update(displays[display]) }
                    space["Displays"] = displays
                }
                spaces[key] = space
            }
            store["Spaces"] = spaces
        }
        guard changed,
              let updated = try? PropertyListSerialization.data(fromPropertyList: store, format: .binary, options: 0)
        else { return false }

        // Keep one copy of the original settings, like the other files Pyralis edits.
        let backup = Paths.configDir.appendingPathComponent("wallpaper-store.pyralis-backup.plist")
        if !FileManager.default.fileExists(atPath: backup.path) {
            try? data.write(to: backup)
        }
        do {
            try updated.write(to: wallpaperStore, options: .atomic)
        } catch {
            NSLog("Pyralis: could not update the wallpaper settings for all Spaces: \(error)")
            return false
        }
        // macOS starts WallpaperAgent again by itself; setting the wallpaper once more wakes it up
        // straight away and makes sure the current screen is right.
        let restart = Process()
        restart.executableURL = URL(fileURLWithPath: "/usr/bin/killall")
        restart.arguments = ["WallpaperAgent"]
        try? restart.run()
        restart.waitUntilExit()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { setWallpaperNow(url) }
        NSLog("Pyralis: wallpaper set on all Spaces")
        return true
    }

    /// The picture file a wallpaper settings entry points to, if it's a single image.
    private static func imagePath(in content: [String: Any]) -> String? {
        guard let choices = content["Choices"] as? [[String: Any]], choices.count == 1,
              let data = choices[0]["Configuration"] as? Data,
              let configuration = (try? PropertyListSerialization.propertyList(from: data, format: nil)) as? [String: Any],
              let url = configuration["url"] as? [String: Any],
              let relative = url["relative"] as? String else { return nil }
        return URL(string: relative)?.standardizedFileURL.path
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
        if config.applyStarship { setStarship(theme) }
        if config.applyFzf { setFzf(theme) }
        if config.applyBat { setBat(theme) }
        if config.applyBtop { setBtop(theme) }
        if config.applyVSCode { setVSCode(theme) }
        if config.applyNeovim { setNeovim(theme) }
        if config.applyAppearance { Appearance.set(dark: !theme.light) }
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

    /// Every config file Ghostty reads on macOS, in the order it reads them. A later file wins, so a
    /// `theme =` line in any of them (for example one left by a config generator website) has to change too.
    private static var ghosttyConfigs: [URL] {
        let support = Paths.home.appendingPathComponent("Library/Application Support/com.mitchellh.ghostty", isDirectory: true)
        return [
            Paths.ghosttyConfig,
            Paths.ghosttyConfig.appendingPathExtension("ghostty"),
            support.appendingPathComponent("config"),
            support.appendingPathComponent("config.ghostty"),
        ]
    }

    private static func setGhostty(_ theme: ThemeDef) {
        guard let name = ghosttyThemeName(for: theme) else {
            NSLog("Pyralis: no matching Ghostty theme for \(theme.name), leaving Ghostty as it is")
            return
        }
        var changed = false
        var hasThemeLine = false
        for file in ghosttyConfigs where FileManager.default.fileExists(atPath: file.path) {
            changed = editLines(of: file) { lines in
                lines.map { line in
                    guard isKey(line.trimmingCharacters(in: .whitespaces), "theme") else { return line }
                    hasThemeLine = true
                    return "theme = \(name)"
                }
            } || changed
        }
        // No theme line anywhere yet: add one to the main config.
        if !hasThemeLine {
            changed = editLines(of: Paths.ghosttyConfig) { ["theme = \(name)"] + $0 } || changed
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
    static func editLines(of url: URL, _ transform: ([String]) -> [String]) -> Bool {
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

    static func isKey(_ trimmedLine: String, _ key: String) -> Bool {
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

/// Light / dark mode for the whole Mac, the same switch as System Settings › Appearance.
/// Uses the hidden macOS function behind that setting (no permission popup needed).
/// Looked up at runtime, so if macOS ever removes it we simply skip it.
enum Appearance {
    private typealias SetFn = @convention(c) (Bool) -> Void
    private typealias GetFn = @convention(c) () -> Bool

    private static let functions: (get: GetFn, set: SetFn)? = {
        guard let get = dlsym(UnsafeMutableRawPointer(bitPattern: -2), "SLSGetAppearanceThemeLegacy"),
              let set = dlsym(UnsafeMutableRawPointer(bitPattern: -2), "SLSSetAppearanceThemeLegacy") else {
            NSLog("Pyralis: switching light/dark mode isn't available on this macOS")
            return nil
        }
        return (unsafeBitCast(get, to: GetFn.self), unsafeBitCast(set, to: SetFn.self))
    }()

    /// Switches only if the Mac isn't in that mode already.
    static func set(dark: Bool) {
        guard let functions, functions.get() != dark else { return }
        functions.set(dark)
        NSLog("Pyralis: switched to \(dark ? "dark" : "light") mode")
    }
}
