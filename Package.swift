// swift-tools-version:5.9
// Pyralis — pick a theme and your whole Mac follows (wallpaper, macOS colours, terminals, editors, …).
import PackageDescription

let package = Package(
    name: "Pyralis",
    platforms: [.macOS(.v14)],
    dependencies: [
        // Updates ("Check for Updates…"). Pinned to one exact version; change it on purpose only.
        .package(url: "https://github.com/sparkle-project/Sparkle", exact: "2.10.1"),
    ],
    targets: [
        .executableTarget(
            name: "Pyralis",
            dependencies: [.product(name: "Sparkle", package: "Sparkle")],
            path: "Sources/Pyralis",
            // Sparkle.framework is copied into Pyralis.app/Contents/Frameworks by scripts/make-app.sh.
            linkerSettings: [.unsafeFlags(["-Xlinker", "-rpath", "-Xlinker", "@executable_path/../Frameworks"])]
        ),
    ]
)
