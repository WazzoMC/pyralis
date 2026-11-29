// Draws the background of the DMG window (the "drag Pyralis to Applications" picture).
// Run:  swift scripts/dmg-background.swift   → assets/dmg/background.tiff (normal + Retina in one file)
// The icons are placed by scripts/dmg-settings.py at (160, 200) and (480, 200) in a 640 × 400 window;
// this picture draws the arrow between them and the line of text underneath.
// Light on purpose: Finder writes the icon names in dark grey over a background picture, even in dark mode.
// The picture is much bigger than the window, so a window made larger (or tiled by a window manager)
// stays filled instead of turning white where the picture ends. Finder pins it to the top-left corner.
import AppKit

let window = NSSize(width: 640, height: 400)   // what the window shows normally
let size = NSSize(width: 1920, height: 1200)  // the whole picture
func color(_ hex: UInt32, _ alpha: CGFloat = 1) -> NSColor {
    NSColor(srgbRed: CGFloat(hex >> 16 & 0xff) / 255, green: CGFloat(hex >> 8 & 0xff) / 255,
            blue: CGFloat(hex & 0xff) / 255, alpha: alpha)
}

func render(scale: CGFloat) -> NSBitmapImageRep {
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(size.width * scale), pixelsHigh: Int(size.height * scale),
                               bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                               colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    rep.size = size // points, so Finder shows the 2× version sharply on Retina screens
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)

    // Drawing uses the window's coordinates (0,0 = its bottom-left corner), which sits at the top of the picture.
    let context = NSGraphicsContext.current!.cgContext
    context.translateBy(x: 0, y: size.height - window.height)

    // Catppuccin Latte: base fading into mantle, with a soft warm glow behind the arrow.
    color(0xe6e9ef).setFill()
    NSRect(x: 0, y: window.height - size.height, width: size.width, height: size.height).fill()
    NSGradient(colors: [color(0xeff1f5), color(0xe6e9ef)])!.draw(in: NSRect(origin: .zero, size: window), angle: -90)
    NSGradient(colors: [color(0xfe640b, 0.08), color(0xfe640b, 0)])!
        .draw(fromCenter: NSPoint(x: 320, y: 200), radius: 0, toCenter: NSPoint(x: 320, y: 200), radius: 190, options: [])

    // The arrow (y is measured from the bottom here; the icons sit at y = 200 from the top = 200 from the bottom).
    let arrow = NSBezierPath()
    arrow.move(to: NSPoint(x: 262, y: 200))
    arrow.line(to: NSPoint(x: 372, y: 200))
    arrow.move(to: NSPoint(x: 356, y: 214))
    arrow.line(to: NSPoint(x: 374, y: 200))
    arrow.line(to: NSPoint(x: 356, y: 186))
    arrow.lineWidth = 5
    arrow.lineCapStyle = .round
    arrow.lineJoinStyle = .round
    color(0xf47b3c).setStroke() // the flame's orange
    arrow.stroke()

    // The line of text near the bottom.
    let paragraph = NSMutableParagraphStyle()
    paragraph.alignment = .center
    let text = NSAttributedString(string: "Drag Pyralis to your Applications folder", attributes: [
        .font: NSFont.systemFont(ofSize: 15, weight: .semibold), .foregroundColor: color(0x4c4f69), .paragraphStyle: paragraph,
    ])
    text.draw(in: NSRect(x: 0, y: 52, width: window.width, height: 24))
    let hint = NSAttributedString(string: "Then open it from Applications or Spotlight", attributes: [
        .font: NSFont.systemFont(ofSize: 12), .foregroundColor: color(0x6c6f85), .paragraphStyle: paragraph,
    ])
    hint.draw(in: NSRect(x: 0, y: 32, width: window.width, height: 20))

    NSGraphicsContext.restoreGraphicsState()
    return rep
}

let image = NSImage(size: size)
image.addRepresentation(render(scale: 1))
image.addRepresentation(render(scale: 2))
let out = URL(fileURLWithPath: CommandLine.arguments.dropFirst().first ?? "assets/dmg/background.tiff")
try! image.tiffRepresentation(using: .lzw, factor: 1)!.write(to: out)
print("Wrote \(out.path)")
