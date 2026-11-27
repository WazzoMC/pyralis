// swift-tools-version:5.9
// Pyralis — theme + wallpaper switcher for a riced macOS (OmniWM, Ghostty, OmniShell bar).
import PackageDescription

let package = Package(
    name: "Pyralis",
    platforms: [.macOS(.v14)],
    targets: [
        .executableTarget(name: "Pyralis", path: "Sources/Pyralis")
    ]
)
