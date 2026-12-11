// The full-screen picker window. It only exists while it's open:
// closing it destroys the window and frees the preview images.

import AppKit
import SwiftUI

/// A soft blur of whatever is behind a window, with an exact strength.
/// Uses the same hidden macOS function as Ghostty's and iTerm2's background blur
/// (the public NSVisualEffectView blur is always strong and can't be tuned).
/// Looked up at runtime, so if macOS ever removes it we simply skip the blur.
enum BackdropBlur {
    private typealias ConnectionFn = @convention(c) () -> Int32
    private typealias BlurFn = @convention(c) (Int32, Int32, Int32) -> Int32

    private static let functions: (ConnectionFn, BlurFn)? = {
        guard let connection = dlsym(UnsafeMutableRawPointer(bitPattern: -2), "CGSMainConnectionID"),
              let blur = dlsym(UnsafeMutableRawPointer(bitPattern: -2), "CGSSetWindowBackgroundBlurRadius") else {
            NSLog("Pyralis: background blur isn't available on this macOS")
            return nil
        }
        return (unsafeBitCast(connection, to: ConnectionFn.self), unsafeBitCast(blur, to: BlurFn.self))
    }()

    @MainActor
    static func set(radius: Int, on window: NSWindow) {
        guard radius > 0, let (connection, blur) = functions else { return }
        _ = blur(connection(), Int32(window.windowNumber), Int32(min(radius, 100)))
    }
}

final class OverlayPanel: NSPanel {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }
}

@MainActor
final class OverlayController {
    private let model: PickerModel
    private var panel: OverlayPanel?
    /// True while the picker is on screen.
    var isOpen: Bool { panel != nil }
    private var keyMonitor: Any?
    private var scrollMonitor: Any?
    /// How far the fingers have moved sideways since the last card step (see `scroll`).
    private var scrolled: CGFloat = 0
    private var activationObserver: NSObjectProtocol?
    private var previousApp: NSRunningApplication?

    /// Screenshot tools take the keyboard while you pick an area; the picker leaves them alone.
    private static let screenshotTools: Set<String> = [
        "com.apple.screencaptureui",      // ⌘⇧3 / ⌘⇧4 / ⌘⇧5
        "com.apple.screenshot.launcher",  // the Screenshot app
        "pl.maketheweb.cleanshotx",       // CleanShot X
        "cc.ffitch.shottr",               // Shottr
    ]

    init(store: Store) {
        model = PickerModel(store: store)
        model.onClose = { [weak self] in self?.close() }
        // Starter wallpapers arrived while the picker is open? Show them straight away.
        WallpaperLibrary.onFinished = { [weak self] _ in
            guard let self else { return }
            model.downloading = false
            model.downloadFailed = WallpaperLibrary.downloadFailed
            if panel != nil { model.rescan() }
        }
    }

    func toggle(_ mode: PickerModel.Mode) {
        if panel != nil {
            if model.mode == mode { close() } else { model.mode = mode }
            return
        }
        open(mode)
    }

    private func open(_ mode: PickerModel.Mode) {
        let mouse = NSEvent.mouseLocation
        guard let screen = NSScreen.screens.first(where: { NSMouseInRect(mouse, $0.frame, false) }) ?? NSScreen.main else { return }
        previousApp = NSWorkspace.shared.frontmostApplication
        model.prepare(mode)
        model.presented = false // the view animates this to true once it's on screen

        let panel = OverlayPanel(contentRect: screen.frame, styleMask: [.borderless, .nonactivatingPanel],
                                 backing: .buffered, defer: false)
        panel.level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.popUpMenuWindow)))
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.isReleasedWhenClosed = false
        panel.hidesOnDeactivate = false
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle, .transient]
        panel.contentView = NSHostingView(rootView: OverlayRoot(model: model))
        panel.setFrame(screen.frame, display: false)
        BackdropBlur.set(radius: model.store.config.overlayBlur, on: panel)
        let animated = model.openStyle != "none"
        panel.alphaValue = animated ? 0 : 1
        panel.makeKeyAndOrderFront(nil)
        NSApp.activate()
        if animated {
            // Fades the blur in; the cards themselves pop or fade in from SwiftUI (OverlayRoot).
            NSAnimationContext.runAnimationGroup { context in
                context.duration = 0.18
                panel.animator().alphaValue = 1
            }
        }

        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let self else { return event }
            let handled = MainActor.assumeIsolated { self.handle(event) }
            return handled ? nil : event
        }
        // Two fingers sideways on a trackpad, or a mouse's scroll wheel: through the cards (see `scroll`).
        scrolled = 0
        scrollMonitor = NSEvent.addLocalMonitorForEvents(matching: .scrollWheel) { [weak self] event in
            guard let self else { return event }
            MainActor.assumeIsolated { self.scroll(event) }
            return nil
        }
        // Only while the picker is open: notice when another app takes the keyboard (see otherAppActivated).
        activationObserver = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didActivateApplicationNotification, object: nil, queue: .main
        ) { [weak self] note in
            let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication
            MainActor.assumeIsolated { self?.otherAppActivated(app) }
        }
        self.panel = panel
    }

    /// Another app took the keyboard while the picker is open. A screenshot does that: when it's done,
    /// macOS hands the keyboard to the app *behind* the picker, so Esc and the arrows stopped working.
    /// If the mouse is still on the picker's screen, take the keyboard back. With more than one screen,
    /// an app you click on another screen keeps it (the mouse is over there). Screenshot tools are left
    /// alone while they're busy; the app that comes after them is caught.
    private func otherAppActivated(_ app: NSRunningApplication?) {
        guard let panel, let app, app != NSRunningApplication.current,
              !Self.screenshotTools.contains(app.bundleIdentifier ?? ""),
              let screen = panel.screen, NSMouseInRect(NSEvent.mouseLocation, screen.frame, false) else { return }
        panel.makeKeyAndOrderFront(nil) // a non-activating panel can take the keys back by itself
        NSApp.activate()
    }

    func close() {
        guard let panel else { return }
        self.panel = nil
        if let keyMonitor {
            NSEvent.removeMonitor(keyMonitor)
            self.keyMonitor = nil
        }
        if let scrollMonitor {
            NSEvent.removeMonitor(scrollMonitor)
            self.scrollMonitor = nil
        }
        if let activationObserver {
            NSWorkspace.shared.notificationCenter.removeObserver(activationObserver)
            self.activationObserver = nil
        }
        // Play the opening animation backwards: the cards shrink a little while everything fades out.
        let animated = model.openStyle != "none"
        withAnimation(.easeIn(duration: animated ? 0.14 : 0)) { model.presented = false }
        NSAnimationContext.runAnimationGroup({ context in
            context.duration = animated ? 0.14 : 0
            panel.animator().alphaValue = 0
        }, completionHandler: {
            MainActor.assumeIsolated {
                panel.orderOut(nil)
                panel.contentView = nil
            }
        })
        Thumbnails.shared.trimMemory()
        _ = previousApp?.activate()
        previousApp = nil
    }

    /// Scrolling moves through the cards like ← and →. A trackpad (or Magic Mouse) scrolls sideways in small
    /// steps: they add up, and every `cardStep` points is one card, following the fingers like a page does,
    /// with the glide after a flick. Up/down on a trackpad is left alone (a slightly diagonal swipe shouldn't
    /// count). A normal mouse wheel only goes up/down, in notches: one notch, one card.
    private static let cardStep: CGFloat = 45

    private func scroll(_ event: NSEvent) {
        if event.phase == .began || event.phase == .mayBegin { scrolled = 0 }
        let step: Int
        if event.hasPreciseScrollingDeltas {
            let dx = event.scrollingDeltaX
            guard abs(dx) > abs(event.scrollingDeltaY) else { return }
            if dx * scrolled < 0 { scrolled = 0 } // changed direction: start over
            scrolled += dx
            guard abs(scrolled) >= Self.cardStep else { return }
            step = scrolled < 0 ? 1 : -1 // fingers to the left: the cards move left, the next one comes in
            scrolled -= Self.cardStep * (scrolled < 0 ? -1 : 1)
        } else {
            let delta = event.scrollingDeltaX != 0 ? event.scrollingDeltaX : event.scrollingDeltaY
            guard delta != 0 else { return }
            step = delta < 0 ? 1 : -1
        }
        model.move(step)
    }

    /// Keyboard controls. Returns true when Pyralis used the key.
    private func handle(_ event: NSEvent) -> Bool {
        let key = event.charactersIgnoringModifiers?.lowercased() ?? ""
        if event.modifierFlags.contains(.command), key == "q" {
            NSApp.terminate(nil)
            return true
        }
        // Which key does what comes from config.jsonc (`pickerKeys`, PickerKeys.swift).
        switch model.keys.action(for: event) {
        case .close: close()
        case .left: model.move(-1)
        case .right: model.move(1)
        case .down: model.nextScope(1)
        case .up: model.nextScope(-1)
        case .apply: model.confirm()
        case .switch: model.toggleMode()
        case .random: model.random()
        case .config:
            ConfigFile.open()
            close()
        case nil: break
        }
        return true // other keys do nothing, but don't reach the app behind either
    }
}
