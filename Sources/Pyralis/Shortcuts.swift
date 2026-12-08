// Shortcuts written as text in config.jsonc, like "hyper+b" or "ctrl+option+space".
//   Modifiers: hyper (= ctrl+option+cmd), ctrl / control, option / opt / alt, cmd / command, shift
//   Keys: a–z, 0–9, f1–f12, space, return, tab, and , . / ; ' [ ] - = `
// At least one of ctrl, option or cmd is required, so a shortcut never steals a normal key while typing.
// An empty text ("") means no shortcut.

import AppKit
import Carbon.HIToolbox

struct Shortcut: Equatable {
    let keyCode: UInt32
    let carbonModifiers: UInt32
    let key: String                          // for menus: "b", "1", " " …
    let modifiers: NSEvent.ModifierFlags

    /// "⌃⌥⌘B", the way macOS menus show shortcuts.
    var symbols: String {
        let text = Self.symbols(for: modifiers)
        if isFunctionKey, let scalar = key.unicodeScalars.first {
            return text + "F\(Int(scalar.value) - NSF1FunctionKey + 1)"
        }
        return text + (Self.names[key] ?? key.uppercased())
    }

    var isFunctionKey: Bool {
        guard let scalar = key.unicodeScalars.first else { return false }
        return (NSF1FunctionKey...NSF12FunctionKey).contains(Int(scalar.value))
    }

    /// "⌃⌥" for just the modifier keys (the recorder shows the ones you're holding).
    static func symbols(for modifiers: NSEvent.ModifierFlags) -> String {
        var text = ""
        if modifiers.contains(.control) { text += "⌃" }
        if modifiers.contains(.option) { text += "⌥" }
        if modifiers.contains(.shift) { text += "⇧" }
        if modifiers.contains(.command) { text += "⌘" }
        return text
    }

    private static let names = [" ": "Space", "\r": "↩", "\t": "⇥"]

    /// The other way round, for the recorder (flame › Change Shortcuts…): pressed keys → the text that
    /// goes into config.jsonc, like "hyper+shift+b". Control+Option+Command together are written as "hyper".
    /// nil if Pyralis can't use that key (arrows, Esc, …). Doesn't check the modifiers: `Shortcut(text)` does.
    static func text(keyCode: UInt16, modifiers: NSEvent.ModifierFlags) -> String? {
        guard let name = keyNames[UInt32(keyCode)] else { return nil }
        var words: [String] = []
        if modifiers.isSuperset(of: [.control, .option, .command]) {
            words.append("hyper")
        } else {
            if modifiers.contains(.control) { words.append("ctrl") }
            if modifiers.contains(.option) { words.append("option") }
            if modifiers.contains(.command) { words.append("cmd") }
        }
        if modifiers.contains(.shift) { words.append("shift") }
        return (words + [name]).joined(separator: "+")
    }

    /// Key code → key name ("b", "space", "f5"), the reverse of `keyCodes`.
    private static let keyNames: [UInt32: String] = Dictionary(
        keyCodes.map { ($0.value.code, $0.key) }, uniquingKeysWith: { first, _ in first }
    )

    /// A shortcut setting from config.jsonc: "" means none; a typo falls back to the default
    /// (registerShortcuts in PyralisApp.swift reports it).
    static func setting(_ text: String, default fallback: String) -> Shortcut? {
        if text.trimmingCharacters(in: .whitespaces).isEmpty { return nil }
        return Shortcut(text) ?? Shortcut(fallback)
    }

    /// Reads "hyper+shift+b". Returns nil for "" and for anything it doesn't understand.
    init?(_ text: String) {
        let parts = text.lowercased().split(separator: "+").map { $0.trimmingCharacters(in: .whitespaces) }
        guard let last = parts.last, let code = Self.keyCodes[last] else { return nil }
        var carbon: UInt32 = 0
        var flags: NSEvent.ModifierFlags = []
        for part in parts.dropLast() {
            switch part {
            case "hyper":
                carbon |= UInt32(controlKey | optionKey | cmdKey); flags.formUnion([.control, .option, .command])
            case "ctrl", "control":
                carbon |= UInt32(controlKey); flags.insert(.control)
            case "option", "opt", "alt":
                carbon |= UInt32(optionKey); flags.insert(.option)
            case "cmd", "command":
                carbon |= UInt32(cmdKey); flags.insert(.command)
            case "shift":
                carbon |= UInt32(shiftKey); flags.insert(.shift)
            default:
                return nil
            }
        }
        guard !flags.isDisjoint(with: [.control, .option, .command]) else { return nil }
        keyCode = code.code
        carbonModifiers = carbon
        key = code.key
        modifiers = flags
    }

    /// Key name → (macOS key code, the character menus use for it).
    private static let keyCodes: [String: (code: UInt32, key: String)] = {
        var table: [String: (code: UInt32, key: String)] = [:]
        let keys: [(String, Int)] = [
            ("a", kVK_ANSI_A), ("b", kVK_ANSI_B), ("c", kVK_ANSI_C), ("d", kVK_ANSI_D), ("e", kVK_ANSI_E),
            ("f", kVK_ANSI_F), ("g", kVK_ANSI_G), ("h", kVK_ANSI_H), ("i", kVK_ANSI_I), ("j", kVK_ANSI_J),
            ("k", kVK_ANSI_K), ("l", kVK_ANSI_L), ("m", kVK_ANSI_M), ("n", kVK_ANSI_N), ("o", kVK_ANSI_O),
            ("p", kVK_ANSI_P), ("q", kVK_ANSI_Q), ("r", kVK_ANSI_R), ("s", kVK_ANSI_S), ("t", kVK_ANSI_T),
            ("u", kVK_ANSI_U), ("v", kVK_ANSI_V), ("w", kVK_ANSI_W), ("x", kVK_ANSI_X), ("y", kVK_ANSI_Y),
            ("z", kVK_ANSI_Z),
            ("0", kVK_ANSI_0), ("1", kVK_ANSI_1), ("2", kVK_ANSI_2), ("3", kVK_ANSI_3), ("4", kVK_ANSI_4),
            ("5", kVK_ANSI_5), ("6", kVK_ANSI_6), ("7", kVK_ANSI_7), ("8", kVK_ANSI_8), ("9", kVK_ANSI_9),
            (",", kVK_ANSI_Comma), (".", kVK_ANSI_Period), ("/", kVK_ANSI_Slash), (";", kVK_ANSI_Semicolon),
            ("'", kVK_ANSI_Quote), ("[", kVK_ANSI_LeftBracket), ("]", kVK_ANSI_RightBracket),
            ("-", kVK_ANSI_Minus), ("=", kVK_ANSI_Equal), ("`", kVK_ANSI_Grave),
        ]
        for (name, code) in keys { table[name] = (UInt32(code), name) }
        table["space"] = (UInt32(kVK_Space), " ")
        table["return"] = (UInt32(kVK_Return), "\r")
        table["tab"] = (UInt32(kVK_Tab), "\t")
        let functionKeys = [kVK_F1, kVK_F2, kVK_F3, kVK_F4, kVK_F5, kVK_F6,
                            kVK_F7, kVK_F8, kVK_F9, kVK_F10, kVK_F11, kVK_F12]
        for (index, code) in functionKeys.enumerated() {
            let character = UnicodeScalar(NSF1FunctionKey + index).map { String(Character($0)) } ?? ""
            table["f\(index + 1)"] = (UInt32(code), character)
        }
        return table
    }()
}
