// Finding wallpapers and making small preview images of them.
// Pyralis only READS your wallpaper folder. Previews are cached in
// ~/Library/Caches/Pyralis/thumbnails so big 4K files are decoded only once.

import AppKit
import CryptoKit
import ImageIO
import UniformTypeIdentifiers

struct Wallpaper: Identifiable, Hashable {
    let url: URL
    let relative: String // path inside the wallpaper folder, e.g. "catpuccin style/mountain.jpg"

    var id: String { url.path }

    var topFolder: String {
        guard let slash = relative.firstIndex(of: "/") else { return "" }
        return String(relative[..<slash])
    }

    var title: String {
        url.deletingPathExtension().lastPathComponent
            .replacingOccurrences(of: "_", with: " ")
            .replacingOccurrences(of: "-", with: " ")
    }

    /// Does this wallpaper belong to a theme? Yes if it's in one of the theme's folders
    /// from config.json, or if its folder or file name contains the theme's name.
    func belongs(to theme: ThemeDef, folders: [String]) -> Bool {
        let path = relative.lowercased()
        for folder in folders {
            let clean = folder.lowercased().trimmingCharacters(in: CharacterSet(charactersIn: "/ "))
            if !clean.isEmpty, path.hasPrefix(clean + "/") { return true }
        }
        return theme.keywords.contains { path.contains($0) }
    }
}

enum WallpaperScanner {
    static let extensions: Set<String> = ["jpg", "jpeg", "png", "heic", "webp", "tif", "tiff", "bmp", "gif"]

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
