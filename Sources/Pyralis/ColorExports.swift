// Colour exports: the current theme's colours as small files any app or script can read, the way Linux
// rices share pywal/matugen colours with their bar and window manager. Pyralis never edits those apps'
// configs for this; a config opts in by reading a file, with its own colours as fallback.
//   ~/.config/pyralis/colors/colors.sh    export PYRALIS_ACCENT=0xffRRGGBB   (SketchyBar, JankyBorders, scripts)
//   ~/.config/pyralis/colors/colors.lua   return { accent = 0xffRRGGBB, … } (SbarLua configs)
//   ~/.config/pyralis/colors/colors.json  { "accent": "#RRGGBB", … }
//   ~/.config/pyralis/colors/colors.css   :root { --pyralis-accent: #RRGGBB; … }
// The names are a promise (docs/color-exports.md): new ones may be added, none renamed or removed.
// Written only when a theme is applied (and when macOS switches light/dark for the macOS theme);
// a file that's already right isn't touched. Restore removes them (created-files.json).

import Foundation

/// The colour contract: one fixed list of names, the same in every format, always all there.
struct ExportColors: Equatable {
    /// The names, in the order the files list them. Add new ones at the end; never rename or remove one.
    static let names = ["background", "surface", "overlay", "text", "subtext", "accent", "accent2",
                        "red", "peach", "yellow", "green", "blue", "sapphire", "lavender", "mauve"]

    let id: String      // the theme's id ("nord"); "macos" for both flavours of the macOS theme
    let name: String    // the name shown in the picker
    let light: Bool
    let colors: [(name: String, hex: String)] // "#RRGGBB", in `names` order

    init(_ theme: ThemeDef) {
        id = theme.auto ? PickerModel.macScopeID : theme.id
        name = theme.name
        light = theme.light
        let p = theme.palette
        let values: [String: String] = [
            "background": theme.background, "surface": theme.surface, "overlay": p.overlay, "text": theme.text,
            // Not in the theme: text 30% of the way toward the background, a softer text that still reads.
            "subtext": theme.subtext ?? mixHex(theme.text, theme.background, 0.3),
            "accent": theme.accent, "accent2": theme.accent2,
            "red": p.red, "peach": p.peach, "yellow": p.yellow, "green": p.green, "blue": p.blue,
            "sapphire": p.sapphire, "lavender": p.lavender, "mauve": p.mauve,
        ]
        colors = Self.names.map { ($0, values[$0]!.uppercased()) }
    }

    static func == (a: ExportColors, b: ExportColors) -> Bool {
        a.id == b.id && a.name == b.name && a.light == b.light && a.colors.map(\.hex) == b.colors.map(\.hex)
    }

    /// The colour of one name, as "#RRGGBB".
    func hex(_ name: String) -> String { colors.first { $0.name == name }?.hex ?? "#000000" }

    /// "#RRGGBB" → 0xffrrggbb: fully opaque, the way SketchyBar and JankyBorders write colours.
    static func argb(_ hex: String) -> String { "0xff" + hex.dropFirst().lowercased() }

    // MARK: The files

    private static let note = "Written by Pyralis every time you pick a theme. Don't edit it: your changes would be replaced."
    private static let docs = "Names and examples: https://github.com/WazzoMC/pyralis/blob/main/docs/color-exports.md"

    /// colors.sh: shell variables, colours as 0xAARRGGBB.
    var shell: String {
        var lines = ["# \(Self.note)", "# Colours as 0xAARRGGBB (SketchyBar, JankyBorders). \(Self.docs)",
                     "export PYRALIS_ID=\(Self.shellQuoted(id))",
                     "export PYRALIS_NAME=\(Self.shellQuoted(name))",
                     "export PYRALIS_LIGHT=\(light ? 1 : 0)"]
        lines += colors.map { "export PYRALIS_\($0.name.uppercased())=\(Self.argb($0.hex))" }
        return lines.joined(separator: "\n") + "\n"
    }

    /// colors.lua: a table, colours as 0xAARRGGBB numbers.
    var lua: String {
        var lines = ["-- \(Self.note)", "-- Colours as 0xAARRGGBB (SketchyBar's Lua API). \(Self.docs)", "return {",
                     "  id = \(Self.luaQuoted(id)),",
                     "  name = \(Self.luaQuoted(name)),",
                     "  light = \(light),"]
        lines += colors.map { "  \($0.name) = \(Self.argb($0.hex))," }
        return (lines + ["}"]).joined(separator: "\n") + "\n"
    }

    /// colors.json: "#RRGGBB" strings. JSON has no comments, so the note is the first key.
    var json: String {
        var lines = ["  \"_note\": \(Self.jsonQuoted(Self.note + " " + Self.docs)),",
                     "  \"id\": \(Self.jsonQuoted(id)),",
                     "  \"name\": \(Self.jsonQuoted(name)),",
                     "  \"light\": \(light),"]
        lines += colors.enumerated().map { "  \"\($0.element.name)\": \"\($0.element.hex)\"\($0.offset == colors.count - 1 ? "" : ",")" }
        return (["{"] + lines + ["}"]).joined(separator: "\n") + "\n"
    }

    /// colors.css: custom properties on :root.
    var css: String {
        var lines = ["/* \(Self.note) */", "/* \(Self.docs) */", ":root {"]
        lines += colors.map { "  --pyralis-\($0.name): \($0.hex);" }
        return (lines + ["}"]).joined(separator: "\n") + "\n"
    }

    // MARK: Quoting
    // Colours are always "#RRGGBB" (checked when the theme is read). Names come from theme files, which
    // people share, and colors.sh is *run* by shells that source it: a name like $(…) must stay text.

    /// Single quotes: the shell reads everything inside literally; a ' inside becomes '\''.
    static func shellQuoted(_ text: String) -> String {
        "'" + text.replacingOccurrences(of: "'", with: "'\\''") + "'"
    }

    static func luaQuoted(_ text: String) -> String {
        var out = "\""
        for scalar in text.unicodeScalars {
            switch scalar {
            case "\\": out += "\\\\"
            case "\"": out += "\\\""
            case "\n": out += "\\n"
            case _ where scalar.value < 0x20: out += String(format: "\\%03d", scalar.value)
            default: out.unicodeScalars.append(scalar)
            }
        }
        return out + "\""
    }

    static func jsonQuoted(_ text: String) -> String {
        guard let data = try? JSONSerialization.data(withJSONObject: text, options: [.fragmentsAllowed, .withoutEscapingSlashes]),
              let quoted = String(data: data, encoding: .utf8) else { return "\"\"" }
        return quoted
    }
}

// MARK: Writing them

extension Applier {
    static var colorsFolder: URL { Paths.configDir.appendingPathComponent("colors", isDirectory: true) }

    /// Writes the four colour files. True if any of them changed (so apps reading them should reload).
    @discardableResult
    static func writeColorExports(_ colors: ExportColors) -> Bool {
        try? FileManager.default.createDirectory(at: colorsFolder, withIntermediateDirectories: true)
        var changed = false
        for (file, text) in [("colors.sh", colors.shell), ("colors.lua", colors.lua),
                             ("colors.json", colors.json), ("colors.css", colors.css)] {
            if writeIfChanged(text, to: colorsFolder.appendingPathComponent(file)) { changed = true }
        }
        return changed
    }

    // MARK: Apps that read them

    /// SketchyBar runs its config again, so one that sources colors.sh (or requires colors.lua) gets the
    /// new colours. Only if it's installed and running; its config is never edited.
    static func reloadSketchyBar() {
        guard let sketchybar = commandPath("sketchybar") else { return }
        Commands.ifRunning("sketchybar") {
            Commands.run(sketchybar, ["--reload"]) { outcome in
                if !outcome.succeeded { NSLog("Pyralis: sketchybar --reload didn't work: \(outcome.lastError)") }
            }
        }
    }

    /// The JankyBorders colours last sent to it in this run, so the same ones aren't sent again.
    private static var lastBorders: [String]?

    /// JankyBorders: the active window border becomes the theme's accent → accent2 gradient, live.
    /// Calling `borders` with settings while it runs changes the running one; if it isn't running, nothing
    /// is called (that would start a second one). The inactive colour, width and style stay yours, and
    /// bordersrc is never edited.
    static func setJankyBorders(_ colors: ExportColors) {
        let settings = ["active_color=gradient(top_left=\(ExportColors.argb(colors.hex("accent"))),"
                        + "bottom_right=\(ExportColors.argb(colors.hex("accent2"))))"]
        guard settings != lastBorders, let borders = commandPath("borders") else { return }
        Commands.ifRunning("borders") {
            Commands.run(borders, settings) { outcome in
                if outcome.succeeded { lastBorders = settings } else { NSLog("Pyralis: JankyBorders didn't take the colours: \(outcome.lastError)") }
            }
        }
    }

    /// After Restore: the colour files are gone, so SketchyBar reloads (its config falls back to its own
    /// colours) and JankyBorders gets your own bordersrc again, if you have one.
    static func colorAppsAfterRestore(config: PyralisConfig) {
        // The colours folder is Pyralis's own: if Restore emptied it, it goes too.
        if let left = try? FileManager.default.contentsOfDirectory(atPath: colorsFolder.path), left.isEmpty {
            try? FileManager.default.removeItem(at: colorsFolder)
        }
        if config.applySketchyBar { reloadSketchyBar() }
        lastBorders = nil
        let bordersrc = (ProcessInfo.processInfo.environment["XDG_CONFIG_HOME"].map { URL(fileURLWithPath: $0) }
                         ?? Paths.home.appendingPathComponent(".config"))
            .appendingPathComponent("borders/bordersrc")
        guard config.applyJankyBorders, FileManager.default.fileExists(atPath: bordersrc.path) else { return }
        Commands.ifRunning("borders") {
            let runnable = FileManager.default.isExecutableFile(atPath: bordersrc.path)
            Commands.run(runnable ? bordersrc : URL(fileURLWithPath: "/bin/bash"), runnable ? [] : [bordersrc.path])
        }
    }
}
