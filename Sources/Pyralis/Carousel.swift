// The pickers' carousel, in two styles (`pickerLayout` in config.jsonc):
//   • coverflow → (default) big cards, the ones beside the selected card turned sideways and stacked.
//   • strip     → a minimal wall of tall, narrow cards side by side, flat, with square-ish corners; the
//                 further from the middle, the smaller. No names and no outline: the middle one is it.
// Only the cards near the selected one are drawn, so 1 000 wallpapers cost the same as 10.
// Self-contained (SwiftUI only), so it can be tried out on its own.

import SwiftUI

enum CarouselStyle: String {
    case strip, coverflow

    init(setting: String) { self = CarouselStyle(rawValue: setting.lowercased()) ?? .coverflow }

    /// How many cards are drawn on each side of the selected one.
    var reach: Int { self == .strip ? 12 : 6 }
    /// Wallpaper card size.
    var wallpaperSize: CGSize { self == .strip ? CGSize(width: 172, height: 460) : CGSize(width: 300, height: 470) }
    /// Theme card size (a strip theme card is a little wider: it holds a name and colour dots).
    var themeSize: CGSize { self == .strip ? CGSize(width: 196, height: 460) : CGSize(width: 300, height: 440) }

    // How the cards look in this style.
    /// Corner roundness in points (0 = square). Changeable in config.jsonc: coverflowRoundness, stripRoundness.
    var defaultCornerRadius: CGFloat { self == .strip ? 4 : 16 }
    /// An accent-coloured outline around the selected card.
    var outlinesSelection: Bool { self == .coverflow }
    /// The wallpaper's name on the selected card.
    var showsNames: Bool { self == .coverflow }
    var hasShadow: Bool { self == .coverflow }
}

/// Where one card goes, relative to the selected card in the middle.
struct CardPlacement: Equatable {
    var x: CGFloat
    var angle: Double   // turn around the vertical axis, in degrees
    var scale: CGFloat
    var opacity: Double
}

extension CarouselStyle {
    func placement(_ distance: Int, cardWidth: CGFloat) -> CardPlacement {
        switch self {
        case .strip: return Self.strip(distance, cardWidth: cardWidth)
        case .coverflow: return Self.coverflow(distance, cardWidth: cardWidth)
        }
    }

    var perspective: CGFloat { self == .strip ? 0 : 0.55 }

    // MARK: Strip

    /// A staircase: the selected card clearly bigger than its neighbours (0.86), then each step 10% smaller:
    /// 1, 0.86, 0.77, 0.70, 0.63, 0.56, 0.51 … down to 0.36.
    private static func stripScale(_ n: Int) -> CGFloat { n == 0 ? 1 : max(0.36, 0.86 * pow(0.9, CGFloat(n - 1))) }

    /// Flat cards right next to each other, 6 points apart.
    private static func strip(_ distance: Int, cardWidth: CGFloat) -> CardPlacement {
        let n = abs(distance)
        var x: CGFloat = 0
        if n > 0 {
            for i in 1...n {
                x += cardWidth * (stripScale(i - 1) + stripScale(i)) / 2 + 6
            }
        }
        let reach = CarouselStyle.strip.reach
        let opacity: Double = n < reach ? 1 : 0.4 // the last one fades, so cards slide in softly
        return CardPlacement(x: distance < 0 ? -x : x, angle: 0, scale: stripScale(n), opacity: opacity)
    }

    // MARK: Cover flow

    private static func coverflow(_ distance: Int, cardWidth: CGFloat) -> CardPlacement {
        let n = abs(distance)
        let x = n == 0 ? 0 : CGFloat(distance.signum()) * (cardWidth * 0.45 + 105 * CGFloat(n))
        let angle: Double = n == 0 ? 0 : (distance < 0 ? 52 : -52)
        let scale = n == 0 ? 1 : max(0.62, 0.86 - 0.05 * CGFloat(n - 1))
        // The selected card and 3 on each side are fully visible; from the 4th on they fade out.
        // Fully opaque also means the blurred background can't show through them.
        let opacity: Double = switch n {
        case 0...3: 1
        case 4: 0.6
        case 5: 0.3
        default: 0.1
        }
        return CardPlacement(x: x, angle: angle, scale: scale, opacity: opacity)
    }
}

struct Carousel<Card: View>: View {
    let style: CarouselStyle
    let count: Int
    let selected: Int
    let cardWidth: CGFloat
    let cardHeight: CGFloat
    let onTap: (Int) -> Void
    let onConfirm: (Int) -> Void
    @ViewBuilder let card: (Int, Bool) -> Card

    private var visible: [Int] {
        guard count > 0 else { return [] }
        return Array(max(0, selected - style.reach)...min(count - 1, selected + style.reach))
    }

    var body: some View {
        ZStack {
            ForEach(visible, id: \.self) { index in
                let distance = index - selected
                let place = style.placement(distance, cardWidth: cardWidth)
                card(index, distance == 0)
                    .scaleEffect(place.scale)
                    .rotation3DEffect(.degrees(place.angle), axis: (x: 0, y: 1, z: 0), perspective: max(style.perspective, 0.01))
                    .offset(x: place.x)
                    .opacity(place.opacity)
                    .zIndex(Double(100 - abs(distance)))
                    .onTapGesture(count: 2) { onConfirm(index) }
                    .onTapGesture { onTap(index) }
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: cardHeight + 60)
        .animation(.spring(response: 0.36, dampingFraction: 0.84), value: selected)
    }
}
