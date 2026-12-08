// Updates, with Sparkle. Pyralis checks when it starts, after the Mac wakes from sleep (at most once a
// day, because Macs mostly sleep instead of shutting down) and when you click "Check for Updates…".
// Never on a timer: Sparkle's own automatic checks are off (SUEnableAutomaticChecks), and waking up is a
// message macOS sends anyway, so Pyralis does nothing while it waits.
// Those automatic checks never show a window: with `installUpdatesAutomatically` (config.jsonc, on by
// default) the update downloads quietly and installs at a quiet moment (no Pyralis window or picker open):
// Pyralis restarts itself in about a second. Turned off, the flame menu says "Update to …" instead.
// Only "Check for Updates…" (you asked) shows Sparkle's windows. Every update must be signed with the project's private key (EdDSA); Info.plist holds the
// matching public key (SUPublicEDKey), so nobody else can push an update.
// Builds without a public key (packaging/sparkle-public-key.txt) have no update settings and skip all this.

import AppKit
import Sparkle

@MainActor
final class Updates: NSObject, SPUUpdaterDelegate, SPUStandardUserDriverDelegate {
    private var controller: SPUStandardUpdaterController?
    private var wakeObserver: NSObjectProtocol?
    /// Is something on screen right now (the picker, a Pyralis window)? Then a quiet install waits.
    var isBusy: () -> Bool = { false }
    /// A downloaded update, ready to install as soon as nothing is on screen.
    private var installNow: (() -> Void)?
    /// An update that was found while installing automatically is off (shown in the flame menu).
    private(set) var waitingVersion: String?

    /// True when this build can update itself (it has a feed and a public key in Info.plist).
    var available: Bool { controller != nil }
    var canCheck: Bool { controller?.updater.canCheckForUpdates ?? false }

    /// Called once at start: sets Sparkle up and checks quietly.
    func start(installAutomatically: Bool) {
        let info = Bundle.main.infoDictionary ?? [:]
        guard info["SUFeedURL"] != nil, info["SUPublicEDKey"] != nil else { return }
        let controller = SPUStandardUpdaterController(startingUpdater: true, updaterDelegate: self, userDriverDelegate: self)
        self.controller = controller
        setInstallAutomatically(installAutomatically)
        backgroundCheck()
        wakeObserver = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didWakeNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.checkAfterWake() }
        }
    }

    /// A check nobody asked for (start, waking up), so it never shows anything:
    ///  • installing automatically: Sparkle downloads quietly, then `willInstallUpdateOnQuit` below takes over.
    ///  • otherwise: only reads the appcast (no window is even prepared, so no memory is used for one) and
    ///    `didFindValidUpdate` puts "Update to …" in the flame menu.
    private func backgroundCheck() {
        guard let updater = controller?.updater, updater.canCheckForUpdates else { return }
        if updater.automaticallyDownloadsUpdates {
            updater.checkForUpdatesInBackground()
        } else {
            updater.checkForUpdateInformation()
        }
    }

    nonisolated func updater(_ updater: SPUUpdater, didFindValidUpdate item: SUAppcastItem) {
        let version = item.displayVersionString
        MainActor.assumeIsolated {
            if !(controller?.updater.automaticallyDownloadsUpdates ?? true) { waitingVersion = version }
        }
    }

    /// config.jsonc's `installUpdatesAutomatically` (read again whenever config.jsonc is).
    func setInstallAutomatically(_ on: Bool) {
        guard let updater = controller?.updater, updater.automaticallyDownloadsUpdates != on else { return }
        updater.automaticallyDownloadsUpdates = on
    }

    /// After waking up: install a downloaded update that was waiting, or check if the last check was more
    /// than a day ago. Waits a minute first, because Wi-Fi usually isn't back yet the moment the Mac wakes
    /// (a single delayed step, not a timer).
    private func checkAfterWake() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 60) { [weak self] in
            MainActor.assumeIsolated {
                guard let self else { return }
                if self.installNow != nil { self.installIfQuiet(); return }
                guard let updater = self.controller?.updater, updater.canCheckForUpdates else { return }
                if let last = updater.lastUpdateCheckDate, Date().timeIntervalSince(last) < 24 * 60 * 60 { return }
                self.backgroundCheck()
            }
        }
    }

    /// "Check for Updates…": always shows an answer (an update, "you're up to date", or what went wrong).
    func checkNow() {
        NSApp.activate()
        controller?.checkForUpdates(nil)
    }

    /// Restarts into the downloaded update, unless something is on screen (then it waits for the next
    /// wake-up; Sparkle also installs it whenever Pyralis quits).
    private func installIfQuiet() {
        guard let installNow, !isBusy() else { return }
        self.installNow = nil
        NSLog("Pyralis: installing the downloaded update and restarting")
        installNow()
    }

    // Sparkle downloaded an update by itself (installing automatically is on): take over installing it.
    nonisolated func updater(_ updater: SPUUpdater, willInstallUpdateOnQuit item: SUAppcastItem,
                             immediateInstallationBlock immediateInstallHandler: @escaping () -> Void) -> Bool {
        MainActor.assumeIsolated {
            installNow = immediateInstallHandler
            installIfQuiet()
        }
        return true
    }

    // Just in case Sparkle finds an update on its own: never a window out of nowhere (the flame menu says
    // "Update to …" instead, and clicking it shows Sparkle's window).
    nonisolated var supportsGentleScheduledUpdateReminders: Bool { true }

    nonisolated func standardUserDriverShouldHandleShowingScheduledUpdate(_ update: SUAppcastItem,
                                                                        andInImmediateFocus immediateFocus: Bool) -> Bool {
        let version = update.displayVersionString
        MainActor.assumeIsolated { waitingVersion = version }
        return false
    }

    // While Sparkle's windows are open, Pyralis has a Dock icon (DockIcon.swift), so they can't get lost
    // behind other apps (for example the "Install and Relaunch" window after the download).
    nonisolated func standardUserDriverWillHandleShowingUpdate(_ handleShowingUpdate: Bool, forUpdate update: SUAppcastItem,
                                                               state: SPUUserUpdateState) {
        MainActor.assumeIsolated { DockIcon.show("update") }
    }

    nonisolated func standardUserDriverWillShowModalAlert() {
        MainActor.assumeIsolated { DockIcon.show("update-alert") } // "You're up to date", errors
    }

    nonisolated func standardUserDriverDidShowModalAlert() {
        MainActor.assumeIsolated { DockIcon.hide("update-alert") }
    }

    nonisolated func standardUserDriverWillFinishUpdateSession() {
        MainActor.assumeIsolated { DockIcon.hide("update") }
    }
}
