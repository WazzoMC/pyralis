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
        Restore.rememberWallpaperOnce()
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
        Appearance.backUpColorsOnce() // before light/dark or any colour changes, for Restore
        if config.applyBorders { setBorders(theme) }
        if config.applyAppearance {
            if theme.auto { Appearance.setAutomatic() } else { Appearance.set(dark: !theme.light) }
        }
        if config.applyMacColors { Appearance.setColors(theme) }
        // These follow the macOS theme's light/dark Auto by themselves.
        if config.applyBar { setBarTheme(theme) }
        if config.applyGhostty { setGhostty(theme) }
        if config.applyVSCode { setVSCode(theme) }
        if config.applyObsidian { setObsidian(theme, config: config) }
        applyFixedColors(theme.flavour(dark: Appearance.isDark), config: config)
        if config.applyZen { setZen(theme) }
    }

    /// The macOS theme is on and macOS just switched light/dark: the apps that only take one set of
    /// colours get the other flavour (PyralisApp listens for the switch; nothing runs in between).
    static func followAppearance(_ theme: ThemeDef, config: PyralisConfig) {
        let flavour = theme.flavour(dark: Appearance.isDark)
        // Picking the macOS theme switches macOS to Auto, and macOS then says it switched: those
        // colours are already applied, so the apps (and your onThemeChange commands) don't get them twice.
        guard theme.auto, flavour.id != lastFlavour else { return }
        applyFixedColors(flavour, config: config)
    }

    /// The theme (or macOS theme flavour) `applyFixedColors` last applied in this run.
    private static var lastFlavour: String?

    /// Apps with one fixed set of colours (for the macOS theme: its current light or dark flavour).
    private static func applyFixedColors(_ theme: ThemeDef, config: PyralisConfig) {
        lastFlavour = theme.id
        if config.applyKitty { setKitty(theme) }
        if config.applyWezTerm { setWezTerm(theme) }
        if config.applyAlacritty { setAlacritty(theme) }
        if config.applyStarship { setStarship(theme) }
        if config.applyFzf { setFzf(theme) }
        if config.applyBat { setBat(theme) }
        if config.applyBtop { setBtop(theme) }
        if config.applyEza { setEza(theme) }
        if config.applyLazygit { setLazygit(theme) }
        if config.applyTmux { setTmux(theme) }
        if config.applyNeovim { setNeovim(theme) } // open Neovim windows switch live
        // Colour exports last, so apps and commands reading them see everything else already done.
        let colors = ExportColors(theme)
        if config.applyColorExports, writeColorExports(colors), config.applySketchyBar { reloadSketchyBar() }
        if config.applyJankyBorders { setJankyBorders(colors) }
        Hooks.run(config.onThemeChange, colors: colors) // every time, also when nothing changed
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
                    // The theme's OmniShell theme; "native" is the macOS look, light or dark with the Mac.
                    out[index] = "theme = \"\(theme.omnishell)\""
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
            appURL("Ghostty")?.appendingPathComponent("Contents/Resources/ghostty/themes"),
            Paths.home.appendingPathComponent(".config/ghostty/themes"),
        ].compactMap { $0 }
        for name in theme.ghostty {
            for folder in folders where FileManager.default.fileExists(atPath: folder.appendingPathComponent(name).path) {
                return name
            }
        }
        return nil
    }

    /// A theme with no Ghostty theme of its own (or one this Ghostty doesn't have, like most themes you
    /// make yourself): Pyralis writes one from the theme's terminal colours, as
    /// ~/.config/ghostty/themes/pyralis-<id> (Restore removes it). Returns its name.
    private static func writeGhosttyTheme(_ theme: ThemeDef) -> String? {
        guard !theme.auto else { return nil }
        let folder = Paths.home.appendingPathComponent(".config/ghostty/themes", isDirectory: true)
        let name = "pyralis-\(theme.id)"
        let file = folder.appendingPathComponent(name)
        let c = theme.terminal
        let lines = ["# Written by Pyralis from the \(theme.name) theme (changes here get replaced).",
                     "background = \(c.background)", "foreground = \(c.foreground)",
                     "cursor-color = \(c.cursor)", "cursor-text = \(c.cursorText)",
                     "selection-background = \(c.selectionBackground)",
                     "selection-foreground = \(c.selectionForeground)"]
            + c.palette.enumerated().map { "palette = \($0.offset)=\($0.element)" }
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        writeIfChanged(lines.joined(separator: "\n") + "\n", to: file)
        return FileManager.default.fileExists(atPath: file.path) ? name : nil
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
        let existing = ghosttyConfigs.filter { FileManager.default.fileExists(atPath: $0.path) }
        guard appInstalled("Ghostty") || !existing.isEmpty else { return } // no Ghostty on this Mac
        // The macOS theme: Ghostty switches between the light and dark one by itself, like the Mac.
        let pair = theme.auto
            ? ghosttyThemeName(for: theme.flavour(dark: false)).flatMap { light in
                ghosttyThemeName(for: theme.flavour(dark: true)).map { "light:\(light),dark:\($0)" } }
            : nil
        guard let name = pair ?? ghosttyThemeName(for: theme) ?? writeGhosttyTheme(theme) else {
            logOnce("no matching Ghostty theme for \(theme.name), leaving Ghostty as it is")
            return
        }
        var changed = false
        var hasThemeLine = false
        for file in existing {
            changed = editLines(of: file) { lines in
                lines.map { line in
                    guard isKey(line.trimmingCharacters(in: .whitespaces), "theme") else { return line }
                    hasThemeLine = true
                    return "theme = \(name)"
                }
            } || changed
        }
        // No theme line anywhere yet: add one to the first config, or start a config if there's none.
        if !hasThemeLine {
            if let first = existing.first {
                changed = editLines(of: first) { ["theme = \(name)"] + $0 } || changed
            } else {
                try? FileManager.default.createDirectory(at: Paths.ghosttyConfig.deletingLastPathComponent(),
                                                         withIntermediateDirectories: true)
                changed = writeIfChanged("theme = \(name)\n", to: Paths.ghosttyConfig) || changed
            }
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

    /// System Settings' "Auto" (light by day, dark at night). The same hidden function Apple's Shortcuts
    /// app uses for "Set Appearance → Automatic"; it saves AppleInterfaceStyleSwitchesAutomatically.
    private static let autoFunctions: (get: GetFn, set: SetFn)? = {
        guard let get = dlsym(UnsafeMutableRawPointer(bitPattern: -2), "SLSGetAppearanceThemeSwitchesAutomatically"),
              let set = dlsym(UnsafeMutableRawPointer(bitPattern: -2), "SLSSetAppearanceThemeSwitchesAutomatically") else {
            NSLog("Pyralis: light/dark Auto isn't available on this macOS")
            return nil
        }
        return (unsafeBitCast(get, to: GetFn.self), unsafeBitCast(set, to: SetFn.self))
    }()

    /// Switches only if the Mac isn't in that mode already. Turns Auto off first: a theme with its
    /// own mode should stay that way, not flip back at sunset.
    static func set(dark: Bool) {
        if let autoFunctions, autoFunctions.get() {
            autoFunctions.set(false)
            NSLog("Pyralis: light/dark Auto turned off")
        }
        guard let functions, functions.get() != dark else { return }
        functions.set(dark)
        NSLog("Pyralis: switched to \(dark ? "dark" : "light") mode")
    }

    /// Is the Mac in dark mode right now? (Also while on Auto: whatever Auto picked.)
    static var isDark: Bool {
        functions?.get() ?? (NSApp.effectiveAppearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua)
    }

    /// Light/dark on Auto (the macOS theme). macOS then picks the right mode itself.
    static func setAutomatic() {
        guard let autoFunctions, !autoFunctions.get() else { return }
        autoFunctions.set(true)
        NSLog("Pyralis: light/dark set to Auto")
    }

    // MARK: Colours (System Settings › Appearance)

    /// Accent colour ("Color"), text highlight colour, and the icon, widget & folder colour.
    /// Accent and highlight are ordinary settings; after changing them Pyralis sends the same
    /// "colours changed" notice System Settings sends, so open apps recolour straight away.
    static func setColors(_ theme: ThemeDef) {
        let global = kCFPreferencesAnyApplication // the same place as `defaults write -g`
        backUpColorsOnce()
        func write(_ key: String, _ value: CFPropertyList?) { // nil removes it: back to macOS's default
            CFPreferencesSetValue(key as CFString, value, global, kCFPreferencesCurrentUser, kCFPreferencesAnyHost)
        }
        if theme.mac.system {
            // Apple's defaults are "no value": Multicolor accent, blue controls, automatic highlight.
            ["AppleAccentColor", "AppleAquaColorVariant", "AppleHighlightColor"].forEach { write($0, nil) }
        } else {
            write("AppleAccentColor", theme.mac.accent.rawValue as CFNumber)
            write("AppleAquaColorVariant", (theme.mac.accent == .graphite ? 6 : 1) as CFNumber) // grey or coloured controls
            // Highlight: the tint mixed into the background, so selected text stays readable in light and dark themes.
            let tint = rgbComponents(theme.mac.tint), base = rgbComponents(theme.palette.base)
            func mix(_ a: Double, _ b: Double) -> Double { a + (b - a) * 0.35 }
            let highlight = String(format: "%.6f %.6f %.6f Other",
                                   mix(base.red, tint.red), mix(base.green, tint.green), mix(base.blue, tint.blue))
            write("AppleHighlightColor", highlight as CFString)
        }
        colorsChanged()
        if let hex = theme.mac.system ? nil : theme.mac.tint {
            // Tinted + Auto (6), colour "Other" (10) = the theme's own.
            let c = rgbComponents(hex)
            setIcons(style: 6, tint: 10, color: CGColor(srgbRed: c.red, green: c.green, blue: c.blue, alpha: 1))
        } else {
            setIcons(style: 0, tint: 0, color: nil) // Default + Auto, colour Automatic
        }
    }

    /// Saves the change and sends the same "colours changed" notice System Settings sends.
    private static func colorsChanged() {
        CFPreferencesSynchronize(kCFPreferencesAnyApplication, kCFPreferencesCurrentUser, kCFPreferencesAnyHost)
        for name in ["AppleColorPreferencesChangedNotification", "AppleAquaColorVariantChanged"] {
            DistributedNotificationCenter.default().postNotificationName(
                NSNotification.Name(name), object: nil, userInfo: nil, deliverImmediately: true)
        }
    }

    static let colorKeys = ["AppleAccentColor", "AppleAquaColorVariant", "AppleHighlightColor",
                            "AppleIconAppearanceTheme", "AppleIconAppearanceTintColor", "AppleIconAppearanceCustomTintColor",
                            "AppleInterfaceStyle", "AppleInterfaceStyleSwitchesAutomatically"]
    private static let colorsBackup = Paths.configDir.appendingPathComponent("macos-colors.pyralis-backup.json")

    /// Like the backup next to every config file Pyralis edits: before it changes macOS's colours or
    /// light/dark the first time, your own settings are saved once to
    /// ~/.config/pyralis/macos-colors.pyralis-backup.json. A setting still on macOS's default is saved as null.
    static func backUpColorsOnce() {
        let file = colorsBackup
        guard !FileManager.default.fileExists(atPath: file.path) else { return }
        try? FileManager.default.createDirectory(at: Paths.configDir, withIntermediateDirectories: true)
        var saved: [String: Any] = ["_note": "Your macOS colours before Pyralis changed them. Flame › Restore Original Setup… puts them back."]
        for key in colorKeys {
            saved[key] = CFPreferencesCopyValue(key as CFString, kCFPreferencesAnyApplication,
                                                kCFPreferencesCurrentUser, kCFPreferencesAnyHost) ?? NSNull()
        }
        guard JSONSerialization.isValidJSONObject(saved),
              let data = try? JSONSerialization.data(withJSONObject: saved, options: [.prettyPrinted, .sortedKeys]) else { return }
        try? data.write(to: file, options: .atomic)
    }

    /// Restore: puts back the colours, icon style and light/dark saved in the backup.
    /// Returns false if there is no backup (Pyralis never changed them).
    static func restoreColors() -> Bool {
        guard let data = try? Data(contentsOf: colorsBackup),
              let saved = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] else { return false }
        for key in ["AppleAccentColor", "AppleAquaColorVariant", "AppleHighlightColor"] where saved.keys.contains(key) {
            let value = saved[key].flatMap { $0 is NSNull ? nil : $0 as CFPropertyList }
            CFPreferencesSetValue(key as CFString, value, kCFPreferencesAnyApplication, kCFPreferencesCurrentUser, kCFPreferencesAnyHost)
        }
        colorsChanged()
        // The icon settings are saved as names; System Settings lists them in this order (checked on macOS 27).
        let styles = ["RegularAutomatic", "RegularLight", "RegularDark", "ClearAutomatic", "ClearLight", "ClearDark",
                      "TintedAutomatic", "TintedLight", "TintedDark"]
        let tints = ["Automatic", "Hardware", "Red", "Orange", "Yellow", "Green", "Blue", "Purple", "Pink", "Graphite", "Other"]
        let style = (saved["AppleIconAppearanceTheme"] as? String).flatMap { styles.firstIndex(of: $0) } ?? 0
        let tint = (saved["AppleIconAppearanceTintColor"] as? String).flatMap { tints.firstIndex(of: $0) } ?? 0
        // "Choose Color…" is saved as "red green blue alpha", each 0–1.
        let parts = (saved["AppleIconAppearanceCustomTintColor"] as? String)?.split(separator: " ").compactMap { Double($0) } ?? []
        let color = parts.count == 4 ? CGColor(srgbRed: parts[0], green: parts[1], blue: parts[2], alpha: parts[3]) : nil
        setIcons(style: UInt32(style), tint: UInt32(tint), color: color)
        // Light/dark (backups from before the macOS theme don't have it: then it stays as it is).
        if saved.keys.contains("AppleInterfaceStyle") || saved.keys.contains("AppleInterfaceStyleSwitchesAutomatically") {
            if saved["AppleInterfaceStyleSwitchesAutomatically"] as? Bool == true {
                setAutomatic()
            } else {
                set(dark: saved["AppleInterfaceStyle"] as? String == "Dark")
            }
        }
        return true
    }

    /// "Icon & widget style" and "Icon, widget & folder color" live in macOS's window server
    /// (SkyLight), in its hidden SLSIconAppearanceConfiguration class, the one System Settings uses.
    /// Looked up at runtime: if a macOS update removes it, this is simply skipped.
    /// Themes use Tinted + Auto: only Tinted shows the colour, and Auto follows the light/dark mode
    /// Pyralis switches (a new Mac starts on Default/Dark, where the colour never shows: the
    /// fresh-account test, 29 Nov 2026). The macOS theme uses Default + Auto with colour Automatic.
    /// `color` (for "Other") is left as it is when nil.
    private static func setIcons(style: UInt32, tint: UInt32, color: CGColor?) {
        dlopen("/System/Library/PrivateFrameworks/SkyLight.framework/SkyLight", RTLD_LAZY)
        let fetch = NSSelectorFromString("fetchCurrentIconAppearanceConfiguration")
        let selectors = ["iconAppearanceTheme", "iconTintColorName", "otherIconTintColor", "setIconAppearanceTheme:",
                         "setIconTintColorName:", "setOtherIconTintColor:", "save"].map(NSSelectorFromString)
        guard let type = NSClassFromString("SLSIconAppearanceConfiguration") as AnyObject?,
              type.responds(to: fetch),
              let config = type.perform(fetch)?.takeUnretainedValue() as? NSObject,
              selectors.allSatisfy({ config.responds(to: $0) }) else {
            NSLog("Pyralis: changing the icon colour isn't available on this macOS")
            return
        }
        typealias GetNumber = @convention(c) (AnyObject, Selector) -> UInt32
        typealias SetNumber = @convention(c) (AnyObject, Selector, UInt32) -> Void
        typealias GetColor = @convention(c) (AnyObject, Selector) -> Unmanaged<CGColor>?
        typealias SetColor = @convention(c) (AnyObject, Selector, CGColor) -> Void
        func get(_ name: String) -> UInt32 {
            let s = NSSelectorFromString(name)
            return unsafeBitCast(config.method(for: s), to: GetNumber.self)(config, s)
        }
        func set(_ name: String, _ value: UInt32) {
            let s = NSSelectorFromString(name)
            unsafeBitCast(config.method(for: s), to: SetNumber.self)(config, s, value)
        }
        // macOS has nine styles, in threes: 0–2 Regular, 3–5 Clear, 6–8 Tinted, each Automatic/Light/Dark
        // (saved as "RegularAutomatic" … "TintedDark"; System Settings' "Default" and "Dark" are both
        // Regular). Checked on macOS 27: Tinted + Auto = 6 ("TintedAutomatic"), Default + Auto = 0
        // ("RegularAutomatic"). Tint colours: 0 = Automatic, 1 = Hardware, 2–9 Red…Graphite, 10 = "Other".
        let getColor = NSSelectorFromString("otherIconTintColor")
        let currentColor = unsafeBitCast(config.method(for: getColor), to: GetColor.self)(config, getColor)?.takeUnretainedValue()
        if get("iconAppearanceTheme") == style, get("iconTintColorName") == tint, color == nil || currentColor == color { return }
        set("setIconAppearanceTheme:", style)
        set("setIconTintColorName:", tint)
        if let color {
            let setColor = NSSelectorFromString("setOtherIconTintColor:")
            unsafeBitCast(config.method(for: setColor), to: SetColor.self)(config, setColor, color)
        }
        config.perform(NSSelectorFromString("save"))
    }
}
