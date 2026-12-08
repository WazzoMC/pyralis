// flame › Change Shortcuts…: a small window where you record the two shortcuts by pressing them.
// Click a shortcut, press the new keys, and it's saved to config.jsonc and works straight away.
// Costs nothing while idle: keys are only watched while you're recording, with a *local* event monitor
// (it only sees keys typed into Pyralis's own window, so no permission is needed), and the window is
// destroyed when it closes. While recording, Pyralis's own shortcuts are off, so pressing the current one
// records it instead of opening a picker.

import AppKit
import Carbon.HIToolbox
import SwiftUI

@MainActor
final class ShortcutsController: NSObject, NSWindowDelegate {
    private let model: ShortcutsModel
    private let onClose: () -> Void
    private var window: NSWindow?

    /// `listen(false)` turns Pyralis's shortcuts off while recording; `listen(true)` registers them again
    /// (with any new ones from config.jsonc).
    init(store: Store, listen: @escaping (Bool) -> Void, onClose: @escaping () -> Void) {
        model = ShortcutsModel(store: store, listen: listen)
        self.onClose = onClose
        super.init()
    }

    func show() {
        DockIcon.show("shortcuts") // a Dock icon while the window is open (DockIcon.swift)
        if let window {
            if window.isMiniaturized { window.deminiaturize(nil) }
            NSApp.activate()
            window.makeKeyAndOrderFront(nil)
            return
        }
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 460, height: 300),
                              styleMask: [.titled, .closable, .miniaturizable, .fullSizeContentView],
                              backing: .buffered, defer: false)
        window.titlebarAppearsTransparent = true
        window.titleVisibility = .hidden
        window.title = "Pyralis Shortcuts"
        window.isMovableByWindowBackground = true
        window.isReleasedWhenClosed = false
        window.delegate = self
        let view = NSHostingView(rootView: ShortcutsView(model: model) { [weak window] in window?.performClose(nil) })
        window.setContentSize(view.fittingSize)
        window.contentView = view
        window.center()
        self.window = window
        NSApp.activate()
        window.makeKeyAndOrderFront(nil)
    }

    func windowWillClose(_ notification: Notification) {
        guard let window else { return }
        self.window = nil
        model.stopRecording()
        window.delegate = nil
        window.orderOut(nil)
        window.contentView = nil
        DockIcon.hide("shortcuts")
        onClose()
    }
}

@MainActor
final class ShortcutsModel: ObservableObject {
    enum Picker: CaseIterable, Identifiable {
        case wallpapers, themes
        var id: Self { self }
        var title: String { self == .wallpapers ? "Wallpaper picker" : "Theme picker" }
        var setting: WritableKeyPath<PyralisConfig, String> {
            self == .wallpapers ? \.wallpaperShortcut : \.themeShortcut
        }
        var other: Picker { self == .wallpapers ? .themes : .wallpapers }
    }

    /// The shortcut being recorded right now, if any.
    @Published private(set) var recording: Picker?
    /// The modifier keys held down while recording ("⌃⌥"), so you see something happen.
    @Published private(set) var held = ""
    /// What went wrong with the last keys you pressed, in plain words.
    @Published private(set) var message: String?
    /// The two shortcut settings as saved in config.jsonc (shown in the window).
    @Published private(set) var texts: [Picker: String] = [:]

    let theme: ThemeDef
    private let store: Store
    private let listen: (Bool) -> Void
    private var monitor: Any?

    init(store: Store, listen: @escaping (Bool) -> Void) {
        self.store = store
        self.listen = listen
        theme = store.theme
        readSettings()
    }

    private func readSettings() {
        for picker in Picker.allCases { texts[picker] = store.config[keyPath: picker.setting] }
    }

    /// The shortcut as it works now ("⌥B"), "None" for "".
    func symbols(_ picker: Picker) -> String {
        shortcut(picker)?.symbols ?? "None"
    }

    private func shortcut(_ picker: Picker) -> Shortcut? {
        Shortcut.setting(texts[picker] ?? "", default: PyralisConfig()[keyPath: picker.setting])
    }

    var isDefault: Bool {
        let defaults = PyralisConfig()
        return Picker.allCases.allSatisfy { texts[$0] == defaults[keyPath: $0.setting] }
    }

    /// Click on a shortcut: start recording it (or stop, clicking it again).
    func toggle(_ picker: Picker) {
        if recording == picker { stopRecording(); return }
        message = nil
        held = ""
        if recording == nil { listen(false) }
        recording = picker
        if monitor == nil {
            // Runs on the main thread (local monitors always do). nil = the key is used up here.
            monitor = NSEvent.addLocalMonitorForEvents(matching: [.keyDown, .flagsChanged]) { [weak self] event in
                let type = event.type, keyCode = event.keyCode, flags = event.modifierFlags
                let used = MainActor.assumeIsolated {
                    self?.handle(type: type, keyCode: keyCode, modifiers: flags) ?? false
                }
                return used ? nil : event
            }
        }
    }

    func stopRecording() {
        if let monitor { NSEvent.removeMonitor(monitor) }
        monitor = nil
        held = ""
        guard recording != nil else { return }
        recording = nil
        turnShortcutsOn()
    }

    func resetToDefaults() {
        stopRecording()
        let defaults = PyralisConfig()
        save { config in
            config.wallpaperShortcut = defaults.wallpaperShortcut
            config.themeShortcut = defaults.themeShortcut
        }
        turnShortcutsOn()
    }

    /// Registers the shortcuts again; one that another app already uses shows up as the message.
    private func turnShortcutsOn() {
        listen(true)
        if let problem = store.shortcutProblems.first { message = problem }
    }

    /// One key press while recording. Returns true if it was used here.
    private func handle(type: NSEvent.EventType, keyCode: UInt16, modifiers: NSEvent.ModifierFlags) -> Bool {
        guard let picker = recording else { return false }
        let flags = modifiers.intersection([.control, .option, .command, .shift])
        if type == .flagsChanged {
            held = Shortcut.symbols(for: flags)
            return false
        }
        if flags.isEmpty, keyCode == UInt16(kVK_Escape) {
            stopRecording()
            return true
        }
        if flags.isEmpty, [kVK_Delete, kVK_ForwardDelete].map(UInt16.init).contains(keyCode) {
            record("", for: picker) // no shortcut (the flame menu still opens the picker)
            return true
        }
        guard let text = Shortcut.text(keyCode: keyCode, modifiers: flags) else {
            message = "That key can't be used. Try a letter, a number, F1–F12, Space, Return or Tab."
            return true
        }
        guard let shortcut = Shortcut(text) else {
            message = "Hold Control, Option or Command too (or Caps Lock, if it's your Hyper key)."
            return true
        }
        // ⌘ alone (+ ⇧) is what apps use for their own menus: ⌘Q, ⌘⇧S… Taking one would break it everywhere.
        if flags.isSubset(of: [.command, .shift]), !shortcut.isFunctionKey {
            message = "\(shortcut.symbols) belongs to apps (like ⌘Q). Add Control or Option."
            return true
        }
        if self.shortcut(picker.other) == shortcut {
            message = "\(shortcut.symbols) already opens the \(picker.other.title.lowercased())."
            return true
        }
        record(text, for: picker)
        return true
    }

    private func record(_ text: String, for picker: Picker) {
        message = nil
        save { $0[keyPath: picker.setting] = text }
        stopRecording() // turns the shortcuts back on, with the new one
    }

    private func save(_ change: (inout PyralisConfig) -> Void) {
        if !store.updateConfig(change) {
            message = "config.jsonc has a mistake, so nothing was saved. Fix it first (flame › Open Config File)."
        }
        readSettings()
    }
}

struct ShortcutsView: View {
    @ObservedObject var model: ShortcutsModel
    let close: () -> Void

    private var background: Color { Color(hex: model.theme.background) }
    private var surface: Color { Color(hex: model.theme.surface) }
    private var text: Color { Color(hex: model.theme.text) }
    private var accent: Color { Color(hex: model.theme.mac.tint) }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Shortcuts").font(.system(size: 22, weight: .bold))
                Text("Click a shortcut, then press the new keys.")
                    .font(.system(size: 13))
                    .foregroundStyle(text.opacity(0.7))
            }
            VStack(spacing: 10) {
                ForEach(ShortcutsModel.Picker.allCases) { row($0) }
            }
            .padding(16)
            .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(surface))
            hint
            footer
        }
        .padding(.horizontal, 28)
        .padding(.top, 34)
        .padding(.bottom, 22)
        .frame(width: 460, alignment: .leading)
        .background(background)
        .foregroundStyle(text)
        .onExitCommand { if model.recording == nil { close() } } // Esc while recording only cancels that
    }

    private func row(_ picker: ShortcutsModel.Picker) -> some View {
        let isRecording = model.recording == picker
        return HStack {
            Text(picker.title).font(.system(size: 13))
            Spacer()
            Button { model.toggle(picker) } label: {
                Text(isRecording ? (model.held.isEmpty ? "Press keys…" : model.held + "…") : model.symbols(picker))
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .foregroundStyle(isRecording ? accent : text)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .frame(minWidth: 110)
                    .background(RoundedRectangle(cornerRadius: 7, style: .continuous).fill(background))
                    .overlay(RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .strokeBorder(isRecording ? accent : text.opacity(0.15), lineWidth: 1.5))
                    .contentShape(Rectangle())
                    .animation(.easeOut(duration: 0.15), value: isRecording)
            }
            .buttonStyle(.plain)
        }
    }

    @ViewBuilder private var hint: some View {
        if let message = model.message {
            Label(message, systemImage: "exclamationmark.triangle.fill")
                .font(.system(size: 11.5))
                .foregroundStyle(text.opacity(0.85))
                .fixedSize(horizontal: false, vertical: true)
        } else {
            Text(model.recording != nil
                 ? "Esc cancels. Delete removes the shortcut (the flame menu still opens the picker)."
                 : "Caps Lock works too, once it's a Hyper key (Karabiner-Elements or Hyperkey): press Caps Lock and a key.")
                .font(.system(size: 11.5))
                .foregroundStyle(text.opacity(0.65))
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var footer: some View {
        HStack {
            if !model.isDefault {
                Button("Use the defaults") { model.resetToDefaults() }
                    .buttonStyle(.plain)
                    .font(.system(size: 12.5))
                    .foregroundStyle(text.opacity(0.7))
            }
            Spacer()
            Button(action: close) {
                Text("Done")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(background)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 8)
                    .background(Capsule().fill(accent))
            }
            .buttonStyle(.plain)
            .keyboardShortcut(.defaultAction)
        }
    }
}
