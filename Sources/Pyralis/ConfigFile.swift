// config.jsonc: your settings, as JSON with comments (JSONC). Pyralis writes the file once, with a
// note above every setting, and after that only changes single values in place (the welcome window,
// Change Shortcuts…) or adds a setting that's new in this version. Your own comments, order and
// spacing stay as they are.

import AppKit

enum ConfigFile {
    private struct Group {
        let title: String
        var note: [String] = []
        /// Each setting with its note: above the setting, or at the end of its line (`inline`).
        let settings: [(key: String, note: [String])]
        var inline = false
    }

    private static let groups: [Group] = [
        Group(title: "Shortcuts",
              note: ["Like \"option+b\", \"ctrl+cmd+w\" or \"hyper+b\" (hyper = ctrl+option+cmd); \"\" = none.",
                     "Easiest to change with flame › Change Shortcuts…"],
              settings: [("wallpaperShortcut", []), ("themeShortcut", [])]),
        Group(title: "The pickers", settings: [
            ("pickerLayout", ["How the cards are laid out:",
                              "  \"coverflow\" → big cards, the ones beside the selected card turned sideways",
                              "  \"strip\"     → minimal: a wall of tall, narrow cards side by side, no names"]),
            ("coverflowRoundness", ["How round the card corners are, in points: 0 = square, bigger = rounder.",
                                    "One for each layout."]),
            ("stripRoundness", []),
            ("pickerAnimation", ["How the picker opens: \"pop\", \"fade\" or \"none\"."]),
            ("minimalPicker", ["true: hide the key hints and folder tabs until you need them."]),
            ("overlayBlur", ["How much the picker blurs what's behind it: 0 = none, 12 = soft."]),
            ("overlayDim", ["true: darken what's behind the picker."]),
            ("pickerKeys", ["The keys in the pickers: each action with a list of keys. A key is a letter or other",
                            "character, or left, right, up, down, return, space, tab, esc, delete, home, end,",
                            "pageup, pagedown. The hints show the first key of each. [] = none."]),
        ]),
        Group(title: "Wallpapers", settings: [
            ("wallpaperRoot", ["The folder with one folder of wallpapers per theme."]),
            ("wallpaperAllSpaces", ["Show a picked wallpaper on every Space."]),
            ("transition", ["The transition: \"shuffle\", \"grow-left\", \"grow-center\", \"wave\", \"circle\" or \"none\"."]),
            ("transitionFrom", ["Only for \"circle\": where it starts (\"left\", \"right\", \"top\", \"bottom\", \"center\", \"cursor\")",
                                "and how many seconds it takes."]),
            ("transitionDuration", []),
        ]),
        Group(title: "What a theme changes",
              note: ["true = on, false = off. Apps that aren't installed are skipped."],
              settings: [
                ("applyAppearance", ["light or dark mode"]),
                ("applyMacColors", ["accent, highlight and folder colour"]),
                ("applyBar", ["OmniShell bar"]),
                ("applyBorders", ["OmniWM window borders"]),
                ("applyGhostty", []), ("applyKitty", []), ("applyWezTerm", []), ("applyAlacritty", []),
                ("applyStarship", []), ("applyFzf", []), ("applyBat", []), ("applyBtop", []), ("applyEza", []),
                ("applyLazygit", []), ("applyTmux", []),
                ("applyVSCode", ["also VSCodium and Cursor"]),
                ("applyNeovim", []), ("applyObsidian", []),
                ("applyZen", ["Zen browser accent colour, the next time Zen starts"]),
                ("applyColorExports", ["colour files any app can read, in ~/.config/pyralis/colors/"]),
                ("applySketchyBar", ["reload SketchyBar when the colours change"]),
                ("applyJankyBorders", ["JankyBorders window border colour, live"]),
              ],
              inline: true),
        Group(title: "Your own commands", settings: [
            ("onThemeChange", ["Commands to run after every theme change (and after Restore), in the background.",
                               "Like [\"~/bin/my-script.sh\", \"sketchybar --trigger theme_changed\"]. They get PYRALIS_ID, PYRALIS_NAME,",
                               "PYRALIS_LIGHT and PYRALIS_COLORS (the colour files' folder). More in docs/color-exports.md."]),
        ]),
        Group(title: "Other", settings: [
            ("showMenuBarIcon", ["The flame icon in the menu bar (used the next time Pyralis starts)."]),
            ("installUpdatesAutomatically", ["Install updates quietly. false: the flame menu offers them instead."]),
        ]),
    ]

    private static let header = """
        // Pyralis settings. This is JSONC: JSON with comments.
        // Lines starting with // are notes: Pyralis skips them, and you can write your own.
        // Changes apply the next time you open a picker or the flame menu.
        // Every setting explained: https://github.com/WazzoMC/pyralis/blob/main/docs/settings.md
        """

    /// Every setting with its default value.
    static var defaults: [String: Any] {
        guard let data = try? JSONEncoder().encode(PyralisConfig()),
              let values = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] else { return [:] }
        return values
    }

    /// Opens config.jsonc in the app you use for .jsonc files (a code editor), or TextEdit if there isn't
    /// one: a Mac without a code editor has no app for .jsonc, and macOS would only show an error.
    @MainActor
    static func open() {
        let file = Paths.configFile
        if NSWorkspace.shared.urlForApplication(toOpen: file) != nil {
            NSWorkspace.shared.open(file)
        } else if let textEdit = NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.apple.TextEdit") {
            NSWorkspace.shared.open([file], withApplicationAt: textEdit, configuration: NSWorkspace.OpenConfiguration())
        }
    }

    // MARK: Reading

    /// The settings in a config.jsonc (comments allowed), or nil if it has a mistake.
    static func values(in text: String) -> [String: Any]? {
        (try? JSONSerialization.jsonObject(with: Data(text.utf8), options: [.json5Allowed])) as? [String: Any]
    }

    // MARK: Writing a whole file

    /// A complete config.jsonc with these values (missing ones get their default). Settings Pyralis
    /// doesn't know (from an older or newer version) are kept at the end.
    static func render(_ values: [String: Any]) -> String {
        typealias Line = (setting: String, note: [String], inline: Bool)
        let all = defaults.merging(values) { _, yours in yours }
        func line(_ key: String, _ note: [String] = [], inline: Bool = false) -> Line {
            ("\"\(key)\" : \(json(all[key] ?? NSNull()))", note, inline)
        }

        var blocks: [(title: String, note: [String], lines: [Line])] = groups.map { group in
            (group.title, group.note, group.settings.filter { all[$0.key] != nil }.map { line($0.key, $0.note, inline: group.inline) })
        }
        let grouped = Set(groups.flatMap { $0.settings.map(\.key) })
        // A new setting that hasn't been given a group here yet still shows up, under Other.
        blocks[blocks.count - 1].lines += defaults.keys.filter { !grouped.contains($0) }.sorted().map { line($0) }
        let unknown = all.keys.filter { !grouped.contains($0) && defaults[$0] == nil }.sorted()
        blocks.append(("Not used by this version of Pyralis", [], unknown.map { line($0) }))
        blocks.removeAll { $0.lines.isEmpty }

        var out = [header, "{"]
        for (b, block) in blocks.enumerated() {
            if b > 0 { out.append("") }
            out.append("  // ── \(block.title) ──")
            out += block.note.map { "  // \($0)" }
            for (l, line) in block.lines.enumerated() {
                let isLast = b == blocks.count - 1 && l == block.lines.count - 1
                let setting = "  \(line.setting)\(isLast ? "" : ",")"
                if line.inline, let note = line.note.first {
                    out.append(setting.padding(toLength: max(setting.count + 2, 36), withPad: " ", startingAt: 0) + "// \(note)")
                } else {
                    out += line.note.map { "  // \($0)" }
                    out.append(setting)
                }
            }
        }
        out.append("}")
        return out.joined(separator: "\n") + "\n"
    }

    // MARK: Changing one setting

    /// The file with one setting changed in place: only its value, so the comma, a comment at the end of
    /// the line and everything else stay. A setting that isn't in the file yet is added before the closing
    /// brace, with its note. Nil if the file doesn't look like a settings file (then don't touch it).
    static func set(_ key: String, to value: Any, in text: String) -> String? {
        let ns = text as NSString
        if let match = settingLine(key).firstMatch(in: text, range: NSRange(location: 0, length: ns.length)) {
            guard !isListOrGroup(match, in: text) else { return nil } // may go over several lines: leave it to you
            return ns.replacingCharacters(in: match.range(at: 3), with: json(value))
        }
        return add(key, value: value, to: text)
    }

    private static func add(_ key: String, value: Any, to text: String) -> String? {
        afterNeighbour(key, value: value, in: text) ?? beforeClosingBrace(key, value: value, in: text)
    }

    /// Next to where it belongs: right after the setting before it in the template (`pickerLayout` for
    /// the roundness settings), if that one is in the file.
    private static func afterNeighbour(_ key: String, value: Any, in text: String) -> String? {
        let order = groups.flatMap(\.settings).map(\.key)
        guard let index = order.firstIndex(of: key) else { return nil }
        for previous in order[..<index].reversed() {
            guard let match = settingLine(previous).firstMatch(in: text, range: NSRange(location: 0, length: (text as NSString).length)),
                  !isListOrGroup(match, in: text) // its comma may be lines further down: try the one before it
            else { continue }
            var result = text as NSString
            let hasComma = match.range(at: 4).location != NSNotFound
            var lineEnd = NSMaxRange(result.lineRange(for: match.range))
            if !hasComma { // it was the last setting: it gets a comma, the new one doesn't
                result = result.replacingCharacters(in: NSRange(location: NSMaxRange(match.range(at: 3)), length: 0), with: ",") as NSString
                lineEnd += 1
            }
            let indent = result.substring(with: match.range(at: 1))
            // Laid out the way `render` would: the note at the end of the line in a group like "What a theme
            // changes", above it otherwise, and a group's title before its first setting.
            let group = groups.first { $0.settings.contains { $0.key == key } }
            let note = group?.settings.first { $0.key == key }?.note ?? []
            let setting = "\(indent)\"\(key)\" : \(json(value, indent: indent))\(hasComma ? "," : "")"
            var lines: String
            if group?.inline == true, let first = note.first {
                lines = setting.padding(toLength: max(setting.count + 2, 36), withPad: " ", startingAt: 0) + "// \(first)"
            } else {
                lines = note.map { "\(indent)// \($0)\n" }.joined() + setting
            }
            if let group, group.settings.first?.key == key {
                lines = "\n\(indent)// ── \(group.title) ──\n" + group.note.map { "\(indent)// \($0)\n" }.joined() + lines
            }
            if lineEnd == result.length, !result.hasSuffix("\n") { lines = "\n" + lines } else { lines += "\n" }
            return result.replacingCharacters(in: NSRange(location: lineEnd, length: 0), with: lines)
        }
        return nil
    }

    /// At the end, before the closing brace.
    private static func beforeClosingBrace(_ key: String, value: Any, in text: String) -> String? {
        let closingBrace = try! NSRegularExpression(pattern: #"^[ \t]*\}"#, options: .anchorsMatchLines)
        guard let closing = closingBrace.matches(in: text, range: NSRange(location: 0, length: (text as NSString).length)).last
        else { return nil }
        var result = text as NSString
        var insertAt = closing.range.location // the start of the closing brace's line
        // The setting before it needs a comma now.
        let last = settingLine(nil).matches(in: text, range: NSRange(location: 0, length: insertAt)).last
        if let last, isListOrGroup(last, in: text) { return nil } // can't tell where it ends: don't touch the file
        if let last, last.range(at: 4).location == NSNotFound {
            result = result.replacingCharacters(in: NSRange(location: NSMaxRange(last.range(at: 3)), length: 0), with: ",") as NSString
            insertAt += 1
        }
        let note = groups.flatMap(\.settings).first { $0.key == key }?.note ?? []
        let lines = note.map { "  // \($0)\n" }.joined() + "  \"\(key)\" : \(json(value))\n"
        return result.replacingCharacters(in: NSRange(location: insertAt, length: 0), with: lines)
    }

    /// A line like `  "key" : value,  // note`. Groups: 1 indent, 2 the colon, 3 the value, 4 the comma.
    /// A line that starts with // doesn't match, so a commented-out setting is left alone.
    private static func settingLine(_ key: String?) -> NSRegularExpression {
        let name = key.map { NSRegularExpression.escapedPattern(for: $0) } ?? #"[^"]+"#
        let pattern = #"^([ \t]*)""# + name + #""([ \t]*:[ \t]*)("(?:[^"\\\n]|\\.)*"|[^\s,/]+)([ \t]*,)?"#
        return try! NSRegularExpression(pattern: pattern, options: .anchorsMatchLines)
    }

    /// A setting whose value is a list [ ] or group { } (onThemeChange): the line-by-line editing above only
    /// understands values on one line, so it never changes these or puts a comma after them.
    private static func isListOrGroup(_ match: NSTextCheckingResult, in text: String) -> Bool {
        let value = (text as NSString).substring(with: match.range(at: 3))
        return value.hasPrefix("[") || value.hasPrefix("{")
    }

    /// One value as JSON: "text", true, 12, 0.8 (decimals the way people type them, not 0.80000000000000004),
    /// ["a", "b"]. A group { } gets one entry per line (`pickerKeys`), `indent` being its setting's indent.
    static func json(_ value: Any, indent: String = "  ") -> String {
        if let list = value as? [Any], !(value is String) {
            return "[" + list.map { json($0, indent: indent) }.joined(separator: ", ") + "]"
        }
        if let group = value as? [String: Any] {
            if group.isEmpty { return "{}" }
            let order = PickerKeys.order
            let keys = order.filter { group[$0] != nil } + group.keys.filter { !order.contains($0) }.sorted()
            let inner = indent + "  "
            return "{\n" + keys.map { "\(inner)\(json($0)) : \(json(group[$0]!, indent: inner))" }.joined(separator: ",\n")
                + "\n\(indent)}"
        }
        var value = value
        if let number = value as? NSNumber, CFGetTypeID(number) == CFNumberGetTypeID(), CFNumberIsFloatType(number) {
            value = NSDecimalNumber(string: "\(number.doubleValue)")
        }
        guard let data = try? JSONSerialization.data(withJSONObject: value, options: [.fragmentsAllowed, .withoutEscapingSlashes]),
              let text = String(data: data, encoding: .utf8) else { return "null" }
        return text
    }
}
