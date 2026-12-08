// The pickers' keys, from `pickerKeys` in config.jsonc: each action with a list of keys, like
//   "left" : ["left", "h"]
// Arrows by default plus Vim's h/j/k/l. A key is a name for a special key ("left", "return", "esc", …)
// or one character ("h", ","), matched by what the key types, so it follows your keyboard layout.
// ⌘Q always quits Pyralis.

import AppKit

struct PickerKeys {
    enum Action: String, CaseIterable {
        case left, right, up, down, apply, `switch`, random, close, config
    }

    /// One key ("r") or a list of keys (["left", "h"]) in config.jsonc. Written back the way it was read,
    /// so saving another setting never rewrites this one.
    enum Keys: Codable, Equatable {
        case one(String)
        case many([String])

        var list: [String] {
            switch self {
            case .one(let key): return [key]
            case .many(let keys): return keys
            }
        }

        init(from decoder: Decoder) throws {
            let c = try decoder.singleValueContainer()
            if let key = try? c.decode(String.self) {
                self = .one(key)
            } else {
                self = .many(try c.decode([String].self))
            }
        }

        func encode(to encoder: Encoder) throws {
            var c = encoder.singleValueContainer()
            switch self {
            case .one(let key): try c.encode(key)
            case .many(let keys): try c.encode(keys)
            }
        }
    }

    static let defaults: [String: Keys] = [
        "left": .many(["left", "h"]),
        "right": .many(["right", "l"]),
        "up": .many(["up", "k"]),
        "down": .many(["down", "j"]),
        "apply": .many(["return", "space"]),
        "switch": .many(["tab"]),
        "random": .many(["r"]),
        "close": .many(["esc", "q"]),
        "config": .many([","]),
    ]

    /// The order config.jsonc lists the actions in.
    static let order = Action.allCases.map(\.rawValue)

    /// Special keys by name → their key codes (the same on every keyboard layout).
    private static let named: [String: [UInt16]] = [
        "left": [123], "right": [124], "down": [125], "up": [126],
        "return": [36, 76], // the big Return key and the keypad's Enter
        "space": [49], "tab": [48], "esc": [53], "delete": [51],
        "home": [115], "end": [119], "pageup": [116], "pagedown": [121],
    ]
    /// Other ways people write these keys ("arrowleft", "←", "enter").
    private static let aliases = [
        "enter": "return", "escape": "esc", "backspace": "delete",
        "arrowleft": "left", "leftarrow": "left", "←": "left",
        "arrowright": "right", "rightarrow": "right", "→": "right",
        "arrowup": "up", "uparrow": "up", "↑": "up",
        "arrowdown": "down", "downarrow": "down", "↓": "down",
    ]
    /// How each special key looks in the hint bar.
    private static let symbols = [
        "left": "←", "right": "→", "up": "↑", "down": "↓", "return": "↩",
        "space": "Space", "tab": "⇥", "esc": "esc", "delete": "⌫",
        "home": "↖", "end": "↘", "pageup": "⇞", "pagedown": "⇟",
    ]

    private var byCode: [UInt16: Action] = [:]
    private var byCharacter: [String: Action] = [:]
    private var shown: [Action: String] = [:]
    /// Mistakes in `pickerKeys`, in plain words, for the flame menu and the picker.
    private(set) var problems: [String] = []

    init(_ settings: [String: Keys]) {
        for name in settings.keys.sorted() where Action(rawValue: name) == nil {
            problems.append("pickerKeys: \"\(name)\" isn't an action (they are \(Self.order.joined(separator: ", ")))")
        }
        var used: [String: Action] = [:]
        for action in Action.allCases {
            // An action you left out keeps its keys.
            let keys = (settings[action.rawValue] ?? Self.defaults[action.rawValue]!).list
            for raw in keys {
                let lowered = raw.lowercased()
                let name = Self.aliases[lowered] ?? lowered
                if let other = used[name] {
                    problems.append("pickerKeys: \"\(raw)\" is in both \(other.rawValue) and \(action.rawValue)")
                    continue
                }
                if let codes = Self.named[name] {
                    for code in codes { byCode[code] = action }
                    if shown[action] == nil { shown[action] = Self.symbols[name] }
                } else if name.count == 1 {
                    byCharacter[name] = action
                    if shown[action] == nil { shown[action] = name == " " ? "Space" : name.uppercased() }
                } else {
                    problems.append(name.contains("+")
                        ? "pickerKeys: \"\(raw)\": keys with ⌘ ⌥ ⌃ or ⇧ aren't supported here, just one key"
                        : "pickerKeys: \"\(raw)\" isn't a key Pyralis knows")
                    continue
                }
                used[name] = action
            }
        }
    }

    /// The action for a pressed key, or nil.
    func action(for event: NSEvent) -> Action? {
        if let action = byCode[event.keyCode] { return action }
        return byCharacter[event.charactersIgnoringModifiers?.lowercased() ?? ""]
    }

    /// The first key of an action, as the hint bar shows it ("←", "H"), or nil if it has no keys.
    func symbol(_ action: Action) -> String? { shown[action] }
}
