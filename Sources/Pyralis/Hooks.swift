// Running commands in the background: the built-in reloads (SketchyBar, JankyBorders, ColorExports.swift)
// and your own `onThemeChange` commands from config.jsonc.
// Nothing here ever waits on the main thread: a command runs, and when it ends (or is stopped after its
// time limit) the result comes back on the main thread. Nothing runs while idle.
// `onThemeChange` only ever comes from your own config.jsonc, never from a theme file: themes get shared,
// and a downloaded theme must never be able to run commands on your Mac.

import Foundation

@MainActor
enum Commands {
    struct Outcome {
        let status: Int32?   // the exit status; nil if it was stopped for taking too long
        let lastError: String // the last line it wrote to its error output (stderr), if any
        var succeeded: Bool { status == 0 }
    }

    /// Your environment, with the folders command-line tools get installed in (Homebrew, …) in PATH:
    /// an app started from the Dock or at login doesn't get your shell's PATH.
    static func environment(adding extra: [String: String] = [:]) -> [String: String] {
        var env = ProcessInfo.processInfo.environment
        let path = Applier.commandFolders + (env["PATH"] ?? "/usr/bin:/bin:/usr/sbin:/sbin").split(separator: ":").map(String.init)
        var seen = Set<String>()
        env["PATH"] = path.filter { seen.insert($0).inserted }.joined(separator: ":")
        env.merge(extra) { _, new in new }
        return env
    }

    /// Runs a program in the background. After `timeout` seconds it's stopped (and killed 2 s later if it
    /// ignores that). `done` gets the outcome on the main thread.
    static func run(_ executable: URL, _ arguments: [String], environment extra: [String: String] = [:],
                    timeout: TimeInterval = 10, done: (@MainActor (Outcome) -> Void)? = nil) {
        let process = Process()
        process.executableURL = executable
        process.arguments = arguments
        process.environment = environment(adding: extra)
        process.currentDirectoryURL = Paths.home
        process.standardInput = FileHandle.nullDevice
        process.standardOutput = FileHandle.nullDevice
        // Error output goes to a temporary file, not a pipe: a command that leaves something running in
        // the background (`sketchybar &`) would keep a pipe open, and reading it would never finish.
        let errorFile = FileManager.default.temporaryDirectory.appendingPathComponent("pyralis-\(UUID().uuidString).err")
        FileManager.default.createFile(atPath: errorFile.path, contents: nil)
        let errors = try? FileHandle(forWritingTo: errorFile)
        process.standardError = errors ?? FileHandle.nullDevice
        let timedOut = Flag()

        process.terminationHandler = { finished in
            let status = finished.terminationStatus
            try? errors?.close()
            let text = (try? String(contentsOf: errorFile, encoding: .utf8)) ?? ""
            try? FileManager.default.removeItem(at: errorFile)
            let lastLine = text.split(whereSeparator: \.isNewline).last.map(String.init) ?? ""
            DispatchQueue.main.async {
                MainActor.assumeIsolated {
                    done?(Outcome(status: timedOut.value ? nil : status, lastError: String(lastLine.prefix(200))))
                }
            }
        }
        do {
            try process.run()
        } catch {
            try? errors?.close()
            try? FileManager.default.removeItem(at: errorFile)
            done?(Outcome(status: 127, lastError: "couldn't start \(executable.lastPathComponent): \(error.localizedDescription)"))
            return
        }
        // One check when the time is up (not a repeating timer).
        DispatchQueue.main.asyncAfter(deadline: .now() + timeout) {
            guard process.isRunning else { return }
            timedOut.value = true
            process.terminate()
            let pid = process.processIdentifier
            DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                if process.isRunning { kill(pid, SIGKILL) }
            }
        }
    }

    /// Runs `then` (on the main thread) only if a process with exactly this name is running.
    static func ifRunning(_ name: String, then: @escaping @MainActor () -> Void) {
        run(URL(fileURLWithPath: "/usr/bin/pgrep"), ["-x", name], timeout: 5) { outcome in
            if outcome.succeeded { then() }
        }
    }

    /// A true/false that the termination handler (another thread) reads after the main thread set it.
    private final class Flag: @unchecked Sendable {
        private let lock = NSLock()
        private var stored = false
        var value: Bool {
            get { lock.withLock { stored } }
            set { lock.withLock { stored = newValue } }
        }
    }
}

/// `onThemeChange` in config.jsonc: your own commands, run after every theme change and after Restore.
@MainActor
enum Hooks {
    static let timeout: TimeInterval = 10

    /// Commands that went wrong the last time they ran (command → what happened), for the flame menu.
    private static var failed: [String: String] = [:]
    static var problems: [String] { failed.keys.sorted().map { failed[$0]! } }

    /// After a theme change: what was picked and where its colour files are.
    static func run(_ commands: [String], colors: ExportColors) {
        run(commands, environment: ["PYRALIS_ID": colors.id, "PYRALIS_NAME": colors.name,
                                    "PYRALIS_LIGHT": colors.light ? "1" : "0",
                                    "PYRALIS_COLORS": Applier.colorsFolder.path])
    }

    /// After Restore: no theme any more, the colour files are gone, apps go back to their own colours.
    static func runAfterRestore(_ commands: [String]) {
        run(commands, environment: ["PYRALIS_RESTORED": "1", "PYRALIS_COLORS": Applier.colorsFolder.path])
    }

    /// Each command runs in /bin/sh, all at the same time, each with its own time limit.
    private static func run(_ commands: [String], environment: [String: String]) {
        let commands = commands.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
        failed = failed.filter { commands.contains($0.key) } // removed from config.jsonc: forget its warning
        for command in commands {
            Commands.run(URL(fileURLWithPath: "/bin/sh"), ["-c", command], environment: environment, timeout: timeout) { outcome in
                if outcome.succeeded {
                    failed[command] = nil
                    return
                }
                let short = command.count > 40 ? command.prefix(39) + "…" : Substring(command)
                let what = outcome.status.map { "failed (exit \($0))" } ?? "took longer than \(Int(timeout)) s and was stopped"
                let message = "onThemeChange: \"\(short)\" \(what)" + (outcome.lastError.isEmpty ? "" : ": \(outcome.lastError)")
                NSLog("Pyralis: onThemeChange command \"\(command)\" \(what)\(outcome.lastError.isEmpty ? "" : ": \(outcome.lastError)")")
                failed[command] = message
            }
        }
    }
}
