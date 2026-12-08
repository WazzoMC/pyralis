// Browsers. For now: Zen's accent colour (the selected tab, highlights and buttons). Off by default
// (`applyZen` in config.jsonc): browser theming is small for now, so people opt in.
// Zen reads `user.js` in each profile every time it starts, and its `zen.theme.accent-color` setting is
// the accent colour, so Pyralis keeps one line there up to date. It shows up the next time Zen starts:
// while Zen is open it keeps its own settings and would overwrite outside changes.
// Spaces (their gradients) are never touched, so custom spaces and mods like Transparent Zen keep working.
// Firefox and Chrome are left alone on purpose (see ROADMAP.md); they follow light/dark mode by themselves.

import Foundation

extension Applier {
    private static let zenProfiles = Paths.home
        .appendingPathComponent("Library/Application Support/zen/Profiles", isDirectory: true)

    static func setZen(_ theme: ThemeDef) {
        guard appInstalled("Zen") else { return }
        let profiles = (try? FileManager.default.contentsOfDirectory(at: zenProfiles, includingPropertiesForKeys: nil)) ?? []
        let setting = "user_pref(\"zen.theme.accent-color\", \"\(theme.mac.tint)\");"
        // Only real profiles (ones Zen has used, so they have a prefs.js).
        for profile in profiles where FileManager.default.fileExists(atPath: profile.appendingPathComponent("prefs.js").path) {
            let file = profile.appendingPathComponent("user.js")
            let block = ["// Pyralis: Zen's accent colour follows your theme (used the next time Zen starts)", setting]
            if FileManager.default.fileExists(atPath: file.path) {
                editLines(of: file) { lines in
                    var out = lines
                    if let index = out.firstIndex(where: { $0.contains("\"zen.theme.accent-color\"") }) {
                        out[index] = setting
                    } else {
                        while let last = out.last, last.trimmingCharacters(in: .whitespaces).isEmpty { out.removeLast() }
                        out += [""] + block + [""]
                    }
                    return out
                }
            } else {
                writeIfChanged(block.joined(separator: "\n") + "\n", to: file)
            }
        }
    }
}
