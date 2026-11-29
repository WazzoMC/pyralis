// "Move Pyralis to Applications?" — asked when Pyralis is started from somewhere else (Downloads,
// the disk image, or the hidden read-only copy macOS runs downloaded apps from, "App Translocation").
// From there Launch at Login doesn't work, and Spotlight may not find it.
// Moving copies the app into Applications (~/Applications if /Applications isn't writable), removes the
// "downloaded from the internet" mark (the person already allowed Pyralis to open; with the mark left on,
// macOS would keep running it from the hidden copy) and restarts it from there. The original is left
// alone: deleting it from Downloads would make macOS ask for access to that folder.
// Runs once at start, before anything else. Development builds (inside .build/) are never moved.

import AppKit

@MainActor
enum AppMover {
    /// Returns true if this copy is quitting (because a copy in Applications is starting instead).
    static func offerMove(store: Store) -> Bool {
        let here = Bundle.main.bundleURL.resolvingSymlinksInPath()
        guard here.pathExtension == "app", !here.path.contains("/.build/"), !isInApplications(here) else { return false }

        let destination = applicationsFolder().appendingPathComponent(here.lastPathComponent)
        let existing = Bundle(url: destination)?.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String
        let mine = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0"

        // The same or a newer Pyralis is already in Applications: use that one, no questions.
        if let existing, existing.compare(mine, options: .numeric) != .orderedAscending {
            NSLog("Pyralis: started from \(here.path), opening the copy in \(destination.path) instead")
            relaunch(destination)
            return true
        }
        guard !store.state.dontOfferMove else { return false }

        let alert = NSAlert()
        alert.messageText = existing == nil ? "Move Pyralis to Applications?" : "Replace the older Pyralis in Applications?"
        alert.informativeText = (existing == nil
            ? "Pyralis isn't in your Applications folder yet. From there it can start when you log in, and Spotlight always finds it."
            : "Applications has Pyralis \(existing!). This is \(mine). The old one goes to the Bin.")
            + "\n\nYou can delete the copy you downloaded afterwards."
        alert.addButton(withTitle: "Move to Applications")
        alert.addButton(withTitle: "Not Now")
        alert.showsSuppressionButton = true
        alert.suppressionButton?.title = "Don't ask again"
        NSApp.activate()
        let answer = alert.runModal()
        if alert.suppressionButton?.state == .on {
            store.state.dontOfferMove = true
            store.saveState()
        }
        guard answer == .alertFirstButtonReturn else { return false }

        do {
            try move(here, to: destination)
        } catch {
            NSLog("Pyralis: couldn't move to \(destination.path): \(error)")
            let failed = NSAlert()
            failed.messageText = "Pyralis couldn't move itself"
            failed.informativeText = "Drag Pyralis into your Applications folder in Finder instead.\n\n(\(error.localizedDescription))"
            failed.runModal()
            return false
        }
        relaunch(destination)
        return true
    }

    private static func isInApplications(_ url: URL) -> Bool {
        let home = FileManager.default.homeDirectoryForCurrentUser.path
        return url.path.hasPrefix("/Applications/") || url.path.hasPrefix(home + "/Applications/")
    }

    /// /Applications, or ~/Applications for an account that can't write there.
    private static func applicationsFolder() -> URL {
        if FileManager.default.isWritableFile(atPath: "/Applications") {
            return URL(fileURLWithPath: "/Applications", isDirectory: true)
        }
        let mine = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Applications", isDirectory: true)
        try? FileManager.default.createDirectory(at: mine, withIntermediateDirectories: true)
        return mine
    }

    private static func move(_ app: URL, to destination: URL) throws {
        let files = FileManager.default
        if files.fileExists(atPath: destination.path) {
            // An older Pyralis that's running is quit first, then it goes to the Bin.
            let id = Bundle.main.bundleIdentifier ?? ""
            for other in NSRunningApplication.runningApplications(withBundleIdentifier: id)
            where other.processIdentifier != getpid() {
                other.terminate()
            }
            try files.trashItem(at: destination, resultingItemURL: nil)
        }
        try files.copyItem(at: app, to: destination)
        let unmark = Process()
        unmark.executableURL = URL(fileURLWithPath: "/usr/bin/xattr")
        unmark.arguments = ["-d", "-r", "com.apple.quarantine", destination.path]
        unmark.standardError = FileHandle.nullDevice
        try unmark.run()
        unmark.waitUntilExit()
    }

    /// Opens `app` as soon as this copy has quit (so the two never hold the shortcuts at the same time),
    /// then quits this copy.
    private static func relaunch(_ app: URL) {
        let opener = Process()
        opener.executableURL = URL(fileURLWithPath: "/bin/sh")
        opener.arguments = ["-c", "while /bin/kill -0 \(getpid()) 2>/dev/null; do /bin/sleep 0.1; done; /usr/bin/open \"$1\"",
                            "sh", app.path]
        try? opener.run()
        NSApp.terminate(nil)
    }
}
