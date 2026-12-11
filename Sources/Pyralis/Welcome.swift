// The welcome window, shown on the very first start (before any downloads or theme installs), and again
// any time from the menu bar (flame › Welcome…). It shows the shortcuts and the menu bar icon, lists the
// apps a theme will change (only the ones on this Mac, each with a tick), and offers Launch at Login.
// "Start" (or closing the window) saves the ticks to config.jsonc, then the window is destroyed.

import AppKit
import ServiceManagement
import SwiftUI

@MainActor
final class WelcomeController: NSObject, NSWindowDelegate {
    private let store: Store
    private let onDone: () -> Void
    private let model: WelcomeModel
    private var window: NSWindow?

    init(store: Store, onDone: @escaping () -> Void) {
        self.store = store
        self.onDone = onDone
        model = WelcomeModel(store: store)
        super.init()
    }

    func show() {
        DockIcon.show("welcome") // a Dock icon while the window is open (DockIcon.swift)
        if let window { // already open (or minimised): bring it to the front
            if window.isMiniaturized { window.deminiaturize(nil) }
            NSApp.activate()
            window.makeKeyAndOrderFront(nil)
            return
        }
        // A normal window you can move, resize, minimise, put on another workspace and close
        // (the close button saves too).
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 600, height: 660),
                              styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
                              backing: .buffered, defer: false)
        window.titlebarAppearsTransparent = true
        window.titleVisibility = .hidden
        window.title = "Welcome to Pyralis"
        window.isMovableByWindowBackground = true
        window.isReleasedWhenClosed = false
        window.delegate = self
        // Opens just tall enough for everything (the list of apps differs per Mac), but never taller than
        // the screen. Made smaller, the middle part scrolls and the Start button stays at the bottom.
        let measured = NSHostingView(rootView: WelcomeView(model: model, start: {}, scrolls: false).frame(width: 600)).fittingSize
        let screenHeight = (NSScreen.main?.visibleFrame.height ?? 900) - 40
        window.setContentSize(NSSize(width: 600, height: min(measured.height, screenHeight)))
        window.contentMinSize = NSSize(width: 520, height: 360)
        window.contentView = NSHostingView(rootView: WelcomeView(model: model) { [weak self] in self?.finish() })
        window.center()
        self.window = window
        NSApp.activate()
        window.makeKeyAndOrderFront(nil)
    }

    // The close button counts as "Start" with the ticks as they are.
    func windowWillClose(_ notification: Notification) {
        finish()
    }

    private func finish() {
        guard let window else { return } // already finished
        self.window = nil
        let choices = model.choices
        let autoUpdate = model.autoUpdate
        store.updateConfig { config in
            for choice in choices { config[keyPath: choice.setting] = choice.on }
            config.installUpdatesAutomatically = autoUpdate
        }
        let login = SMAppService.mainApp
        do {
            if model.launchAtLogin, login.status != .enabled { try login.register() }
            if !model.launchAtLogin, login.status == .enabled { try login.unregister() }
        } catch {
            NSLog("Pyralis: couldn't change Launch at Login (\(error))")
        }
        store.state.welcomeShown = true
        store.saveState()
        window.delegate = nil
        window.orderOut(nil)
        window.contentView = nil
        DockIcon.hide("welcome")
        onDone()
    }
}

@MainActor
final class WelcomeModel: ObservableObject {
    struct Choice: Identifiable {
        let id: String
        let name: String
        let setting: WritableKeyPath<PyralisConfig, Bool>
        var on: Bool
    }

    @Published var choices: [Choice] = []
    @Published var launchAtLogin = true
    @Published var autoUpdate = true
    let theme: ThemeDef
    let wallpaperShortcut: String
    let themeShortcut: String
    let downloadsWallpapers: Bool
    let installsThemes: Bool    // VS Code / Obsidian get their themes installed after "Start"
    let hasShellTools: Bool     // fzf or bat: they need one line in the shell (README)

    init(store: Store) {
        let config = store.config
        theme = store.theme
        wallpaperShortcut = Shortcut.setting(config.wallpaperShortcut, default: PyralisConfig().wallpaperShortcut)?.symbols ?? "none"
        themeShortcut = Shortcut.setting(config.themeShortcut, default: PyralisConfig().themeShortcut)?.symbols ?? "none"
        downloadsWallpapers = !store.state.starterWallpapers
        // Ticked the first time; afterwards it shows what's set now.
        launchAtLogin = store.state.welcomeShown ? SMAppService.mainApp.status == .enabled : true
        autoUpdate = config.installUpdatesAutomatically

        let app = Applier.appInstalled
        let tool = Applier.isInstalled
        let editors = ["Visual Studio Code", "VSCodium", "Cursor"].filter(app)
        let editorNames = editors.map { $0 == "Visual Studio Code" ? "VS Code" : $0 }.joined(separator: " / ")
        let omniWM = FileManager.default.fileExists(atPath: Paths.omniwm.path)
        // (name, setting, is it on this Mac?)
        let all: [(String, WritableKeyPath<PyralisConfig, Bool>, Bool)] = [
            ("Light / dark mode", \.applyAppearance, true),
            ("macOS accent & icon colours", \.applyMacColors, true),
            ("OmniShell bar", \.applyBar, omniWM),
            ("OmniWM borders", \.applyBorders, omniWM),
            ("Ghostty", \.applyGhostty, app("Ghostty")),
            ("Kitty", \.applyKitty, app("kitty")),
            ("WezTerm", \.applyWezTerm, app("WezTerm")),
            ("Alacritty", \.applyAlacritty, app("Alacritty")),
            ("Starship", \.applyStarship, tool("starship")),
            ("fzf", \.applyFzf, tool("fzf")),
            ("bat", \.applyBat, tool("bat")),
            ("btop", \.applyBtop, tool("btop")),
            ("eza", \.applyEza, tool("eza")),
            ("lazygit", \.applyLazygit, tool("lazygit")),
            ("tmux", \.applyTmux, tool("tmux")),
            (editorNames, \.applyVSCode, !editors.isEmpty),
            ("Neovim", \.applyNeovim, tool("nvim")),
            ("Obsidian", \.applyObsidian, app("Obsidian")),
            ("Zen browser accent", \.applyZen, app("Zen")),
            ("SketchyBar (reload)", \.applySketchyBar, tool("sketchybar")),
            ("JankyBorders", \.applyJankyBorders, tool("borders")),
        ]
        choices = all.filter { $0.2 }.map { Choice(id: $0.0, name: $0.0, setting: $0.1, on: config[keyPath: $0.1]) }
        installsThemes = !editors.isEmpty || app("Obsidian")
        hasShellTools = tool("fzf") || tool("bat")
    }
}

struct WelcomeView: View {
    @ObservedObject var model: WelcomeModel
    let start: () -> Void
    var scrolls = true // false only to measure how tall everything is

    private var background: Color { Color(hex: model.theme.background) }
    private var surface: Color { Color(hex: model.theme.surface) }
    private var text: Color { Color(hex: model.theme.text) }
    private var accent: Color { Color(hex: model.theme.mac.tint) }

    var body: some View {
        VStack(spacing: 0) {
            if scrolls {
                ScrollView { main }
            } else {
                main
            }
            footer
        }
        .frame(maxWidth: .infinity, maxHeight: scrolls ? .infinity : nil)
        .background(background)
        .foregroundStyle(text)
        .onExitCommand(perform: start) // Esc = Start with the ticks as they are
    }

    private var main: some View {
        VStack(alignment: .leading, spacing: 18) {
            header
            card("Shortcuts") {
                shortcutRow(model.wallpaperShortcut, "Wallpaper picker")
                shortcutRow(model.themeShortcut, "Theme picker")
                note(Text("The flame \(Image(systemName: "flame")) in the menu bar has both, plus your settings. Change the shortcuts there too: Change Shortcuts…"))
            }
            card("When you pick a theme, Pyralis changes") {
                LazyVGrid(columns: [GridItem(.flexible(), alignment: .leading), GridItem(.flexible(), alignment: .leading)],
                          alignment: .leading, spacing: 8) {
                    ForEach($model.choices) { $choice in
                        Toggle(choice.name, isOn: $choice.on).toggleStyle(Tick(accent: accent, text: text))
                    }
                }
                note(Text(changesNote))
            }
            VStack(alignment: .leading, spacing: 10) {
                Toggle("Start Pyralis when you log in", isOn: $model.launchAtLogin)
                    .toggleStyle(Tick(accent: accent, text: text))
                Toggle("Install updates by itself, quietly in the background", isOn: $model.autoUpdate)
                    .toggleStyle(Tick(accent: accent, text: text))
            }
            .padding(.horizontal, 4)
        }
        .padding(.horizontal, 32)
        .padding(.top, 36)
        .padding(.bottom, 4)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var footer: some View {
        HStack {
            note(Text("You can change all of this later in config.jsonc."))
            Spacer()
            Button(action: start) {
                Text("Start using Pyralis")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(background)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 10)
                    .background(Capsule().fill(accent))
            }
            .buttonStyle(.plain)
            .keyboardShortcut(.defaultAction)
        }
        .padding(.horizontal, 32)
        .padding(.top, 14)
        .padding(.bottom, 24)
    }

    private var header: some View {
        HStack(spacing: 16) {
            Image(nsImage: NSApp.applicationIconImage)
                .resizable()
                .frame(width: 64, height: 64)
            VStack(alignment: .leading, spacing: 4) {
                Text("Welcome to Pyralis").font(.system(size: 26, weight: .bold))
                Text("Pick a theme and your whole Mac follows: wallpaper, colours, terminal and editors.")
                    .font(.system(size: 13))
                    .foregroundStyle(text.opacity(0.7))
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var changesNote: String {
        var parts = ["Only apps on this Mac are listed. Before Pyralis changes anything for the first time, "
                     + "it keeps a copy of how it was. Put everything back any time: flame › Restore Mac to Before Pyralis…"]
        if model.installsThemes { parts.append("The editor and Obsidian themes are installed in the background after you start.") }
        if model.hasShellTools { parts.append("fzf and bat also need one line in your shell setup (see the README).") }
        if model.downloadsWallpapers { parts.append("A starter set of wallpapers is downloaded to ~/Pictures/pyralis-wallpapers.") }
        return parts.joined(separator: " ")
    }

    private func card<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title.uppercased())
                .font(.system(size: 11, weight: .heavy))
                .foregroundStyle(accent)
            content()
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(surface))
    }

    private func shortcutRow(_ keys: String, _ label: String) -> some View {
        HStack(spacing: 12) {
            Text(keys)
                .font(.system(size: 13, weight: .semibold, design: .rounded))
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .frame(minWidth: 70)
                .background(RoundedRectangle(cornerRadius: 6, style: .continuous).fill(background))
            Text(label).font(.system(size: 13))
        }
    }

    private func note(_ string: Text) -> some View {
        string
            .font(.system(size: 11.5))
            .foregroundStyle(text.opacity(0.65))
            .fixedSize(horizontal: false, vertical: true)
    }
}

/// A rounded tick box in the theme's accent colour.
private struct Tick: ToggleStyle {
    let accent: Color
    let text: Color

    func makeBody(configuration: Configuration) -> some View {
        Button { configuration.isOn.toggle() } label: {
            HStack(spacing: 8) {
                ZStack {
                    RoundedRectangle(cornerRadius: 5, style: .continuous)
                        .fill(configuration.isOn ? accent : .clear)
                    RoundedRectangle(cornerRadius: 5, style: .continuous)
                        .strokeBorder(configuration.isOn ? accent : text.opacity(0.35), lineWidth: 1.5)
                    if configuration.isOn {
                        Image(systemName: "checkmark")
                            .font(.system(size: 10, weight: .heavy))
                            .foregroundStyle(.white)
                    }
                }
                .frame(width: 16, height: 16)
                configuration.label.font(.system(size: 13))
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
