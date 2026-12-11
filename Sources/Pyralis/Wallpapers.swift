// Finding wallpapers and making small preview images of them.
// Wallpapers live in ~/Pictures/pyralis-wallpapers, one folder per theme
// (catppuccin/, tokyo-night/, rose-pine/…). Pyralis only ever ADDS missing folders
// there; it never changes, moves or deletes your pictures. Previews are cached in
// ~/Library/Caches/Pyralis/thumbnails so big 4K files are decoded only once.

import AppKit
import CryptoKit
import ImageIO
import UniformTypeIdentifiers

struct Wallpaper: Identifiable, Hashable {
    let url: URL
    let relative: String // path inside the wallpaper folder, e.g. "catppuccin/mountain.jpg"

    var id: String { url.path }

    /// The theme this wallpaper belongs to: the id of the folder it's in ("catppuccin"), or "" for loose files.
    var themeID: String {
        guard let slash = relative.firstIndex(of: "/") else { return "" }
        return String(relative[..<slash]).lowercased()
    }

    var title: String {
        url.deletingPathExtension().lastPathComponent
            .replacingOccurrences(of: "_", with: " ")
            .replacingOccurrences(of: "-", with: " ")
    }
}

/// Sets up the wallpaper folder: one folder per theme, plus the starter wallpapers from
/// github.com/WazzoMC/pyralis-wallpapers, once per built-in theme (on first start, and again when an
/// update brings a new theme whose folder is empty). Never replaces, moves or deletes a picture
/// that's already there.
@MainActor
enum WallpaperLibrary {
    static let starterURL = URL(string: "https://github.com/WazzoMC/pyralis-wallpapers/archive/refs/heads/main.zip")!

    /// True while the starter wallpapers are downloading.
    private(set) static var downloading = false
    /// True if the last try didn't work (offline?), so an empty picker can say why.
    private(set) static var downloadFailed = false
    /// Called when a download ends (true = the wallpapers are in place).
    static var onFinished: ((Bool) -> Void)?

    /// Runs when Pyralis starts and each time a picker opens. Creating the folders costs almost
    /// nothing. Each built-in theme gets the starter pictures once (state.json `starterThemes`): a theme
    /// whose folder already has pictures just counts as done, the empty ones are filled by one download.
    static func setUp(store: Store) {
        let root = store.wallpaperRoot
        makeFolders(in: root)
        guard !downloading else { return }
        let done = Set(store.state.starterThemes)
        let pending = ThemeDef.all.filter { $0.builtIn && !$0.auto && !done.contains($0.id) }.map(\.id)
        if pending.isEmpty { return } // the usual case: nothing to check
        // Stops at the first picture, and an empty folder is instant.
        let empty = pending.filter { !WallpaperScanner.hasPictures(in: root.appendingPathComponent($0, isDirectory: true)) }
        if empty.count < pending.count {
            store.state.starterThemes += pending.filter { !empty.contains($0) }
            store.state.starterWallpapers = true
            store.saveState()
        }
        if empty.isEmpty { return }
        downloading = true
        Task {
            let ok = await Task.detached(priority: .utility) { await installStarter(for: empty, into: root) }.value
            downloading = false
            downloadFailed = !ok
            if ok {
                // Also the themes the zip had no folder for, so it isn't downloaded again and again.
                store.state.starterThemes += empty.filter { !store.state.starterThemes.contains($0) }
                store.state.starterWallpapers = true
                store.saveState()
            }
            onFinished?(ok)
        }
    }

    /// Creates any missing theme folder (catppuccin/, nord/, …), and macos/ for your own pictures in the
    /// macOS theme (shown in the picker's macOS tab next to macOS's own).
    nonisolated static func makeFolders(in root: URL) {
        let files = FileManager.default
        for theme in ThemeDef.all {
            let folder = root.appendingPathComponent(theme.id, isDirectory: true)
            if !files.fileExists(atPath: folder.path) {
                try? files.createDirectory(at: folder, withIntermediateDirectories: true)
            }
        }
    }

    /// Downloads the starter wallpapers and moves the pictures of `themes` (theme ids whose folders are
    /// empty) into place. Nothing else from the zip is added.
    nonisolated private static func installStarter(for themes: [String], into root: URL) async -> Bool {
        let files = FileManager.default
        let work = files.temporaryDirectory.appendingPathComponent("pyralis-\(UUID().uuidString)", isDirectory: true)
        defer { try? files.removeItem(at: work) }
        do {
            NSLog("Pyralis: downloading the starter wallpapers for \(themes.joined(separator: ", "))…")
            let (zip, response) = try await downloadOrGiveUp(starterURL)
            defer { try? files.removeItem(at: zip) }
            guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw URLError(.badServerResponse) }

            // ditto is macOS's own unzip tool.
            try files.createDirectory(at: work, withIntermediateDirectories: true)
            let unzip = Process()
            unzip.executableURL = URL(fileURLWithPath: "/usr/bin/ditto")
            unzip.arguments = ["-x", "-k", zip.path, work.path]
            try unzip.run()
            unzip.waitUntilExit()
            guard unzip.terminationStatus == 0 else { throw CocoaError(.fileReadCorruptFile) }

            // The zip holds one folder ("pyralis-wallpapers-main") with the theme folders inside.
            guard let top = try files.contentsOfDirectory(at: work, includingPropertiesForKeys: nil)
                .first(where: \.hasDirectoryPath) else { throw CocoaError(.fileReadCorruptFile) }
            let added = merge(from: top, into: root, only: Set(themes))
            NSLog("Pyralis: added \(added) starter files to \(root.path)")
            return true
        } catch {
            NSLog("Pyralis: couldn't download the starter wallpapers, will try again next time (\(error))")
            return false
        }
    }

    /// Downloads a file, but gives up if nothing at all has arrived after 45 seconds: no internet, a hotel
    /// Wi-Fi login page, or a VPN/firewall holding every connection back (macOS would otherwise let it
    /// wait for ever, and the picker would say "Downloading…" for ever). A slow download that's making
    /// progress is never cut off. One delayed check, not a timer.
    nonisolated private static func downloadOrGiveUp(_ url: URL) async throws -> (URL, URLResponse) {
        try await withCheckedThrowingContinuation { continuation in
            let task = URLSession.shared.downloadTask(with: url) { file, response, error in
                guard let file, let response else {
                    continuation.resume(throwing: error ?? URLError(.unknown))
                    return
                }
                // The downloaded file is deleted as soon as this returns, so keep it somewhere first.
                let kept = FileManager.default.temporaryDirectory.appendingPathComponent("pyralis-\(UUID().uuidString).zip")
                do {
                    try FileManager.default.moveItem(at: file, to: kept)
                    continuation.resume(returning: (kept, response))
                } catch {
                    continuation.resume(throwing: error)
                }
            }
            task.resume()
            DispatchQueue.global(qos: .utility).asyncAfter(deadline: .now() + 45) {
                if task.state == .running, task.countOfBytesReceived == 0 {
                    NSLog("Pyralis: no data after 45 seconds (no internet, or a VPN/firewall is holding it back), giving up for now")
                    task.cancel()
                }
            }
        }
    }

    /// Moves the files inside `source`'s theme folders named in `themes` into the same place inside
    /// `root`, skipping hidden files and anything that already exists. Returns how many were added.
    nonisolated private static func merge(from source: URL, into root: URL, only themes: Set<String>) -> Int {
        let files = FileManager.default
        guard let walker = files.enumerator(atPath: source.path) else { return 0 }
        var added = 0
        for case let relative as String in walker {
            let parts = relative.split(separator: "/")
            // Only inside a wanted theme's folder (so not the repo's README either).
            guard parts.count > 1, themes.contains(parts[0].lowercased()) else { continue }
            if parts.contains(where: { $0.hasPrefix(".") }) { continue }
            let from = source.appendingPathComponent(relative)
            var isFolder: ObjCBool = false
            guard files.fileExists(atPath: from.path, isDirectory: &isFolder), !isFolder.boolValue else { continue }
            let to = root.appendingPathComponent(relative)
            if files.fileExists(atPath: to.path) { continue } // never replace your files
            try? files.createDirectory(at: to.deletingLastPathComponent(), withIntermediateDirectories: true)
            if (try? files.moveItem(at: from, to: to)) != nil { added += 1 }
        }
        return added
    }
}

/// macOS's own wallpapers that are on this Mac as real pictures: the built-in ones plus the ones
/// you've downloaded in System Settings. Live and video wallpapers (Sequoia, Macintosh, Tahoe,
/// the aerials…) aren't pictures, and ones that aren't downloaded yet have no picture to show,
/// so neither is listed. Those are one keypress away on the "More in System Settings" card.
enum MacWallpapers {
    static let builtIn = URL(fileURLWithPath: "/System/Library/Desktop Pictures", isDirectory: true)
    static let downloaded = URL(fileURLWithPath: "/System/Library/AssetsV2/com_apple_MobileAsset_DesktopPicture",
                                isDirectory: true)
    static let settings = URL(string: "x-apple.systempreferences:com.apple.Wallpaper-Settings.extension")!
    /// The macOS theme's wallpaper until you pick another: Sonoma is on every Mac Pyralis runs on (14+).
    static let sonoma = builtIn.appendingPathComponent("Sonoma.heic")

    static func scan() -> [Wallpaper] {
        let files = FileManager.default
        func list(_ folder: URL) -> [URL] {
            (try? files.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil, options: .skipsHiddenFiles)) ?? []
        }
        // Downloaded ones sit in <id>.asset/AssetData/<name>.heic
        let urls = list(builtIn) + list(downloaded).flatMap { list($0.appendingPathComponent("AssetData")) }
        return urls
            .filter { WallpaperScanner.extensions.contains($0.pathExtension.lowercased()) }
            .map { Wallpaper(url: $0, relative: "macos/" + $0.lastPathComponent) }
            .sorted { $0.title.localizedStandardCompare($1.title) == .orderedAscending }
    }

    /// Is this file one of macOS's wallpapers?
    static func contains(_ path: String) -> Bool {
        path.hasPrefix(builtIn.path + "/") || path.hasPrefix(downloaded.path + "/")
    }
}

enum WallpaperScanner {
    static let extensions: Set<String> = ["jpg", "jpeg", "png", "heic", "webp", "tif", "tiff", "bmp", "gif"]

    /// Is there at least one picture in this folder? Stops at the first one it finds.
    static func hasPictures(in root: URL) -> Bool {
        guard let walker = FileManager.default.enumerator(at: root, includingPropertiesForKeys: nil,
                                                          options: [.skipsHiddenFiles, .skipsPackageDescendants])
        else { return false }
        for case let url as URL in walker where extensions.contains(url.pathExtension.lowercased()) { return true }
        return false
    }

    static func scan(root: URL) -> [Wallpaper] {
        let rootPath = root.standardizedFileURL.path
        guard let walker = FileManager.default.enumerator(
            at: root,
            includingPropertiesForKeys: nil,
            options: [.skipsHiddenFiles, .skipsPackageDescendants]
        ) else { return [] }

        var found: [Wallpaper] = []
        for case let url as URL in walker where extensions.contains(url.pathExtension.lowercased()) {
            let path = url.standardizedFileURL.path
            var relative = path.hasPrefix(rootPath) ? String(path.dropFirst(rootPath.count)) : url.lastPathComponent
            if relative.hasPrefix("/") { relative.removeFirst() }
            found.append(Wallpaper(url: url, relative: relative))
        }
        return found.sorted { $0.relative.localizedStandardCompare($1.relative) == .orderedAscending }
    }
}

final class Thumbnails: @unchecked Sendable {
    static let shared = Thumbnails()

    private let memory = NSCache<NSString, NSImage>()
    private let queue = OperationQueue()

    private init() {
        memory.countLimit = 40               // keep RAM small
        queue.maxConcurrentOperationCount = 3 // don't hammer the CPU
        queue.qualityOfService = .userInitiated
        try? FileManager.default.createDirectory(at: Paths.thumbnails, withIntermediateDirectories: true)
    }

    func cached(_ url: URL) -> NSImage? {
        memory.object(forKey: url.path as NSString)
    }

    func load(_ url: URL) async -> NSImage? {
        if let image = cached(url) { return image }
        return await withCheckedContinuation { continuation in
            queue.addOperation {
                let image = self.makeThumbnail(for: url)
                if let image { self.memory.setObject(image, forKey: url.path as NSString) }
                continuation.resume(returning: image)
            }
        }
    }

    /// Called when the picker closes so Pyralis goes back to using almost no memory.
    func trimMemory() {
        memory.removeAllObjects()
        queue.cancelAllOperations()
    }

    private func cacheFile(for url: URL) -> URL {
        let attributes = try? FileManager.default.attributesOfItem(atPath: url.path)
        let size = (attributes?[.size] as? NSNumber)?.int64Value ?? 0
        let modified = (attributes?[.modificationDate] as? Date)?.timeIntervalSince1970 ?? 0
        let digest = SHA256.hash(data: Data("\(url.path)|\(size)|\(modified)".utf8))
        let name = digest.prefix(12).map { String(format: "%02x", $0) }.joined()
        return Paths.thumbnails.appendingPathComponent(name + ".jpg")
    }

    private func makeThumbnail(for url: URL) -> NSImage? {
        let file = cacheFile(for: url)
        if let source = CGImageSourceCreateWithURL(file as CFURL, nil),
           let image = CGImageSourceCreateImageAtIndex(source, 0, nil) {
            return NSImage(cgImage: image, size: NSSize(width: image.width, height: image.height))
        }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: 960,
            kCGImageSourceShouldCacheImmediately: true,
        ]
        guard let source = CGImageSourceCreateWithURL(url as CFURL, [kCGImageSourceShouldCache: false] as CFDictionary),
              let image = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary)
        else { return nil }
        if let destination = CGImageDestinationCreateWithURL(file as CFURL, UTType.jpeg.identifier as CFString, 1, nil) {
            CGImageDestinationAddImage(destination, image, [kCGImageDestinationLossyCompressionQuality: 0.82] as CFDictionary)
            CGImageDestinationFinalize(destination)
        }
        return NSImage(cgImage: image, size: NSSize(width: image.width, height: image.height))
    }
}
