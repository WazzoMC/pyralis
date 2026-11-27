// The full-screen picker window. It only exists while it's open:
// closing it destroys the window and frees the preview images.

import AppKit
import SwiftUI

final class OverlayPanel: NSPanel {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }
}

@MainActor
final class OverlayController {
    private let model: PickerModel
    private var panel: OverlayPanel?
    private var keyMonitor: Any?
    private var previousApp: NSRunningApplication?

    init(store: Store) {
        model = PickerModel(store: store)
        model.onClose = { [weak self] in self?.close() }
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
        panel.alphaValue = 0
        panel.makeKeyAndOrderFront(nil)
        NSApp.activate()
        NSAnimationContext.runAnimationGroup { context in
            context.duration = 0.16
            panel.animator().alphaValue = 1
        }

        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let self else { return event }
            let handled = MainActor.assumeIsolated { self.handle(event) }
            return handled ? nil : event
        }
        self.panel = panel
    }

    func close() {
        guard let panel else { return }
        self.panel = nil
        if let keyMonitor {
            NSEvent.removeMonitor(keyMonitor)
            self.keyMonitor = nil
        }
        NSAnimationContext.runAnimationGroup({ context in
            context.duration = 0.12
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

    /// Keyboard controls. Returns true when Pyralis used the key.
    private func handle(_ event: NSEvent) -> Bool {
        let key = event.charactersIgnoringModifiers?.lowercased() ?? ""
        if event.modifierFlags.contains(.command), key == "q" {
            NSApp.terminate(nil)
            return true
        }
        switch event.keyCode {
        case 53: close()                     // esc
        case 123: model.move(-1)             // ←
        case 124: model.move(1)              // →
        case 125: model.nextScope(1)         // ↓
        case 126: model.nextScope(-1)        // ↑
        case 36, 76, 49: model.confirm()     // return, enter, space
        case 48: model.toggleMode()          // tab
        default:
            switch key {
            case "r": model.random()
            case ",":
                NSWorkspace.shared.open(Paths.configFile)
                close()
            default: break
            }
        }
        return true
    }
}
