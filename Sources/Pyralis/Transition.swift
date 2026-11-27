// The circle-reveal wallpaper transition (like swww's "grow").
//
// How it works, per screen:
//   1. A borderless window sits just above the real wallpaper (below desktop icons and apps).
//   2. It shows the new image through a circular mask that grows from a point until it
//      covers the whole screen.
//   3. Then the real macOS wallpaper is set, and the window quietly goes away.
// Nothing stays around afterwards: the windows and the decoded image are freed when it ends.

import AppKit
import ImageIO
import QuartzCore

@MainActor
enum WallpaperTransition {
    /// Where the circle starts.
    enum Origin: String {
        case left, right, top, bottom, center, cursor
    }

    /// How the new wallpaper comes in.
    enum Style {
        /// A soft-edged circle growing from a point.
        case circle(from: Origin, duration: Double)
        /// A curtain with a wavy, flowing bottom edge falling from the top.
        case wave(duration: Double)

        var duration: Double {
            switch self {
            case .circle(_, let duration), .wave(let duration): return duration
            }
        }

        /// The built-in set that "shuffle" picks from.
        static let presets: [String: Style] = [
            "grow-left": .circle(from: .left, duration: 0.8),
            "grow-center": .circle(from: .center, duration: 1.25),
            "wave": .wave(duration: 1.1),
        ]
    }

    /// The preset "shuffle" used last time, so it never picks the same one twice in a row.
    private static var lastShuffled: String?

    /// Turns the config's `transition` setting into a style (nil means "no animation").
    static func style(for config: PyralisConfig) -> Style? {
        switch config.transition {
        case "none":
            return nil
        case "circle":
            let origin = Origin(rawValue: config.transitionFrom) ?? .left
            return .circle(from: origin, duration: min(max(config.transitionDuration, 0.2), 3))
        case let name where Style.presets[name] != nil:
            return Style.presets[name]
        default: // "shuffle", or anything unknown
            let choices = Style.presets.keys.filter { $0 != lastShuffled }
            let name = choices.randomElement() ?? "grow-left"
            lastShuffled = name
            return Style.presets[name]
        }
    }

    /// One running transition. Picking again mid-animation finishes the old one instantly.
    private static var running: Run?

    /// Shows `url` with the given transition, then calls `finish` (which sets the real wallpaper).
    /// `finish` returns true when the desktop needs extra time to redraw (WallpaperAgent restarted).
    static func play(_ url: URL, style: Style, finish: @escaping () -> Bool) {
        running?.skipToEnd()
        let screens = NSScreen.screens
        guard !screens.isEmpty else { _ = finish(); return }

        // Big enough for the largest screen at full Retina resolution, no bigger.
        let neededPixels = screens.map { $0.frame.size.applying(.init(scaleX: $0.backingScaleFactor, y: $0.backingScaleFactor)) }
        let mouse = NSEvent.mouseLocation
        let run = Run(finish: finish)
        running = run

        Task {
            let image = await Task.detached(priority: .userInitiated) {
                decode(url, toFill: neededPixels)
            }.value
            // A newer pick may have replaced this one while the image was loading.
            guard running === run, !run.isDone else { return }
            guard let image else { return run.skipToEnd() }
            run.start(image: image, screens: screens, style: style, mouse: mouse)
        }
    }

    // MARK: One run

    @MainActor
    private final class Run {
        private var windows: [NSWindow] = []
        private var finish: (() -> Bool)?
        private(set) var isDone = false

        init(finish: @escaping () -> Bool) {
            self.finish = finish
        }

        func start(image: CGImage, screens: [NSScreen], style: Style, mouse: NSPoint) {
            CATransaction.begin()
            CATransaction.setCompletionBlock { [weak self] in
                MainActor.assumeIsolated { self?.revealed() }
            }
            for screen in screens {
                windows.append(makeWindow(on: screen, image: image, style: style, mouse: mouse))
            }
            CATransaction.commit()
        }

        /// The circle covers the screen: set the real wallpaper, give macOS a moment to draw it,
        /// then fade our copy away (invisible, since both show the same picture).
        private func revealed() {
            guard !isDone else { return }
            isDone = true
            let restarted = finish?() ?? false
            finish = nil
            let windows = self.windows
            self.windows = []
            // Normally macOS draws the new wallpaper within a moment; after a WallpaperAgent restart
            // it needs about a second, and our copy keeps covering the desktop until then.
            DispatchQueue.main.asyncAfter(deadline: .now() + (restarted ? 1.3 : 0.35)) {
                NSAnimationContext.runAnimationGroup({ context in
                    context.duration = 0.2
                    for window in windows { window.animator().alphaValue = 0 }
                }, completionHandler: {
                    MainActor.assumeIsolated {
                        for window in windows {
                            window.orderOut(nil)
                            window.contentView = nil
                        }
                        if WallpaperTransition.running?.isDone == true { WallpaperTransition.running = nil }
                    }
                })
            }
        }

        /// Stop now and jump straight to the new wallpaper.
        func skipToEnd() {
            if !isDone {
                isDone = true
                _ = finish?()
                finish = nil
            }
            for window in windows {
                window.orderOut(nil)
                window.contentView = nil
            }
            windows = []
            if WallpaperTransition.running === self { WallpaperTransition.running = nil }
        }

        private func makeWindow(on screen: NSScreen, image: CGImage, style: Style, mouse: NSPoint) -> NSWindow {
            let frame = screen.frame
            let window = NSWindow(contentRect: frame, styleMask: .borderless, backing: .buffered, defer: false, screen: screen)
            // Just above the wallpaper, below desktop icons and every app window.
            window.level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.desktopWindow)) + 1)
            window.isOpaque = false
            window.backgroundColor = .clear
            window.hasShadow = false
            window.ignoresMouseEvents = true
            window.isReleasedWhenClosed = false
            window.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle, .transient]

            let size = frame.size
            let scale = screen.backingScaleFactor

            // The new wallpaper, filling the screen the same way macOS will (aspect fill, centred).
            let picture = CALayer()
            picture.frame = CGRect(origin: .zero, size: size)
            picture.contents = image
            picture.contentsGravity = .resizeAspectFill
            picture.masksToBounds = true

            // Only the part of the picture under the mask is visible; animating the mask is the transition.
            switch style {
            case .circle(let origin, let duration):
                picture.mask = circleMask(center: point(for: origin, in: frame, mouse: mouse),
                                          size: size, scale: scale, duration: duration)
            case .wave(let duration):
                picture.mask = waveMask(size: size, scale: scale, duration: duration)
            }

            let root = CALayer()
            root.frame = CGRect(origin: .zero, size: size)
            root.contentsScale = scale
            root.addSublayer(picture)
            let view = NSView(frame: CGRect(origin: .zero, size: size))
            view.layer = root
            view.wantsLayer = true
            window.contentView = view
            window.setFrame(frame, display: false)
            window.orderFront(nil)
            return window
        }

        /// A round layer scaled up from almost nothing; the shadow gives the edge a soft, feathered look.
        private func circleMask(center: CGPoint, size: CGSize, scale: CGFloat, duration: Double) -> CALayer {
            let feather: CGFloat = 28
            let radius = farthestCorner(from: center, in: size) + feather * 2
            let circle = CALayer()
            circle.bounds = CGRect(x: 0, y: 0, width: radius * 2, height: radius * 2)
            circle.position = center
            circle.cornerRadius = radius
            circle.backgroundColor = NSColor.black.cgColor
            feathered(circle, path: CGPath(ellipseIn: circle.bounds, transform: nil), radius: feather, scale: scale)

            let grow = CABasicAnimation(keyPath: "transform.scale")
            grow.fromValue = 0.001
            grow.toValue = 1
            grow.duration = duration
            // Starts briskly, settles gently at the end.
            grow.timingFunction = CAMediaTimingFunction(controlPoints: 0.55, 0.0, 0.15, 1.0)
            circle.add(grow, forKey: "grow")
            return circle
        }

        /// A tall sheet whose bottom edge is a soft sine wave. It slides down over the screen
        /// while the wave drifts sideways, so the edge looks like it's flowing.
        private func waveMask(size: CGSize, scale: CGFloat, duration: Double) -> CALayer {
            let w = size.width, h = size.height
            let feather: CGFloat = 22
            let amplitude = max(h * 0.035, 24)
            let wavelength = w / 2.5
            let sheetHeight = h + amplitude * 2 + feather * 3

            // The sheet spans one extra wavelength on each side so the sideways drift never shows a gap.
            // Its wavy edge sits at y = 0 and it reaches up to sheetHeight.
            let path = CGMutablePath()
            let left = -wavelength, right = w + wavelength
            path.move(to: CGPoint(x: left, y: sheetHeight))
            var x = left
            while x <= right {
                path.addLine(to: CGPoint(x: x, y: amplitude * sin(2 * .pi * x / wavelength)))
                x += 4
            }
            path.addLine(to: CGPoint(x: right, y: amplitude * sin(2 * .pi * right / wavelength)))
            path.addLine(to: CGPoint(x: right, y: sheetHeight))
            path.closeSubpath()

            let sheet = CAShapeLayer()
            sheet.frame = CGRect(origin: .zero, size: size)
            sheet.path = path
            sheet.fillColor = NSColor.black.cgColor
            feathered(sheet, path: path, radius: feather, scale: scale)

            // Start fully above the screen, end with the edge fully below it.
            let start = h + amplitude + feather * 2
            let end = -(amplitude + feather * 2)
            sheet.transform = CATransform3DMakeTranslation(-wavelength, end, 0)

            let fall = CABasicAnimation(keyPath: "transform.translation.y")
            fall.fromValue = start
            fall.toValue = end
            fall.timingFunction = CAMediaTimingFunction(controlPoints: 0.65, 0.0, 0.35, 1.0)
            let drift = CABasicAnimation(keyPath: "transform.translation.x")
            drift.fromValue = 0
            drift.toValue = -wavelength
            drift.timingFunction = CAMediaTimingFunction(name: .easeOut)
            let group = CAAnimationGroup()
            group.animations = [fall, drift]
            group.duration = duration
            sheet.add(group, forKey: "wave")
            return sheet
        }

        /// Softens a mask's edge with a shadow of the same shape.
        private func feathered(_ layer: CALayer, path: CGPath, radius: CGFloat, scale: CGFloat) {
            layer.shadowColor = NSColor.black.cgColor
            layer.shadowOpacity = 1
            layer.shadowRadius = radius
            layer.shadowOffset = .zero
            layer.shadowPath = path
            layer.contentsScale = scale
        }

        /// The circle's start point, in the window's own coordinates (bottom-left is 0,0).
        private func point(for origin: Origin, in frame: CGRect, mouse: NSPoint) -> CGPoint {
            let w = frame.width, h = frame.height
            switch origin {
            case .left: return CGPoint(x: 0, y: h / 2)
            case .right: return CGPoint(x: w, y: h / 2)
            case .top: return CGPoint(x: w / 2, y: h)
            case .bottom: return CGPoint(x: w / 2, y: 0)
            case .center: return CGPoint(x: w / 2, y: h / 2)
            case .cursor:
                guard frame.contains(mouse) else { return CGPoint(x: w / 2, y: h / 2) }
                return CGPoint(x: mouse.x - frame.minX, y: mouse.y - frame.minY)
            }
        }

        private func farthestCorner(from p: CGPoint, in size: CGSize) -> CGFloat {
            let dx = max(p.x, size.width - p.x)
            let dy = max(p.y, size.height - p.y)
            return (dx * dx + dy * dy).squareRoot()
        }
    }

    // MARK: Loading the image

    /// Decodes the image just big enough to fill every screen (keeps memory low for huge wallpapers).
    private nonisolated static func decode(_ url: URL, toFill screens: [CGSize]) -> CGImage? {
        guard let source = CGImageSourceCreateWithURL(url as CFURL, [kCGImageSourceShouldCache: false] as CFDictionary),
              let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
              var width = properties[kCGImagePropertyPixelWidth] as? CGFloat,
              var height = properties[kCGImagePropertyPixelHeight] as? CGFloat,
              width > 0, height > 0 else { return nil }
        // Photos turned sideways by EXIF orientation swap their width and height.
        if let orientation = properties[kCGImagePropertyOrientation] as? Int, orientation >= 5 {
            swap(&width, &height)
        }
        // Aspect fill: the image is scaled until it covers the screen in both directions.
        let longSide = screens.map { screen in
            max(width, height) * max(screen.width / width, screen.height / height)
        }.max() ?? max(width, height)
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceShouldCacheImmediately: true,
            kCGImageSourceThumbnailMaxPixelSize: Int(min(longSide, max(width, height)).rounded(.up)),
        ]
        return CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary)
    }
}
