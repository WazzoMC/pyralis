// What the picker looks like: a soft blur over whatever is on screen (optionally dimmed),
// a 3D "cover flow" carousel of cards, folder tabs at the top and key hints at the bottom.

import AppKit
import SwiftUI

struct OverlayRoot: View {
    @ObservedObject var model: PickerModel
    /// With `minimalPicker` on, the folder tabs and the key hints stay out of the way: the hints show
    /// when the mouse comes near the bottom, the tabs when it comes near them or for a moment after ↑/↓
    /// (`model.tabsFlash`). Off (the default), both always show.
    @State private var mouseNearTabs = false
    @State private var mouseNearHints = false
    @State private var tabsFrame: CGRect = .zero
    @State private var hintsFrame: CGRect = .zero

    private var accent: Color {
        Color(hex: model.mode == .themes ? model.highlightedTheme.accent : model.theme.accent)
    }

    private var minimal: Bool { model.store.config.minimalPicker }
    private var tabsVisible: Bool { !minimal || mouseNearTabs || model.tabsFlash }
    private var hintsVisible: Bool { !minimal || mouseNearHints }

    var body: some View {
        ZStack {
            // Behind the cards: a soft window blur (BackdropBlur, `overlayBlur`) and, only if
            // `overlayDim` is on, a dark tint that gets a bit darker towards the bottom.
            // With the dim off the layer is practically invisible (1% black), but it has to be there:
            // macOS only blurs behind, and only sends clicks to, parts of the window that have pixels.
            // Much fainter than 1% rounds down to "nothing", and both the blur and click-to-close vanish.
            Group {
                if model.store.config.overlayDim {
                    LinearGradient(colors: [.black.opacity(0.22), .black.opacity(0.22), .black.opacity(0.45)],
                                   startPoint: .top, endPoint: .bottom)
                } else {
                    Color.black.opacity(0.01)
                }
            }
                .ignoresSafeArea()
                .contentShape(Rectangle())
                .onTapGesture { model.onClose?() }

            VStack(spacing: 0) {
                Spacer(minLength: 16)
                // Folder tabs sit just above the cards (the empty space keeps the layout steady in themes).
                Group {
                    if model.mode == .wallpapers {
                        ScopeTabs(model: model, accent: accent)
                    } else {
                        Color.clear
                    }
                }
                .frame(height: 30)
                .padding(.horizontal, 56)
                .onGeometryChange(for: CGRect.self) { $0.frame(in: .named("overlay")) } action: { tabsFrame = $0 }
                .revealed(tabsVisible, from: -6)
                .padding(.bottom, 4)
                content
                Spacer(minLength: 16)
                if let problem = model.problem {
                    ProblemPill(text: problem) // a problem always shows: it shouldn't go unnoticed
                        .padding(.bottom, 10)
                }
                HintBar(model: model)
                    .onGeometryChange(for: CGRect.self) { $0.frame(in: .named("overlay")) } action: { hintsFrame = $0 }
                    .revealed(hintsVisible, from: 6)
                    .padding(.bottom, 56)
            }
            // Opening: "pop" grows the picker in from 92% with a little spring (like Hyprland's popin),
            // "fade" only fades it in, "none" shows it straight away. Closing plays it backwards.
            .scaleEffect(model.presented || model.openStyle != "pop" ? 1 : 0.92)
            .opacity(model.presented || model.openStyle == "none" ? 1 : 0)
        }
        .coordinateSpace(.named("overlay"))
        // Only called while the picker is open and the mouse moves: nothing runs while it's still.
        .onContinuousHover(coordinateSpace: .named("overlay")) { phase in
            guard minimal else { return }
            var nearTabs = false
            var nearHints = false
            if case .active(let point) = phase {
                // "Near" = a band around the tab row (down to the top of the cards), and the area
                // around and below the hint bar.
                nearTabs = point.y > tabsFrame.minY - 60 && point.y < tabsFrame.maxY + 4
                nearHints = point.y > hintsFrame.minY - 80
                    && point.x > hintsFrame.minX - 120 && point.x < hintsFrame.maxX + 120
            }
            // Only touch the state when it changes, so moving the mouse doesn't redraw the picker.
            if nearTabs != mouseNearTabs { mouseNearTabs = nearTabs }
            if nearHints != mouseNearHints { mouseNearHints = nearHints }
        }
        .animation(.easeOut(duration: 0.2), value: model.mode)
        .onAppear {
            let animation: Animation = model.openStyle == "pop"
                ? .spring(response: 0.38, dampingFraction: 0.72)
                : .easeOut(duration: 0.2)
            withAnimation(animation) { model.presented = true }
        }
    }

    @ViewBuilder private var content: some View {
        switch model.mode {
        case .wallpapers:
            if model.cardCount == 0 {
                if model.loading {
                    ProgressView().controlSize(.large)
                } else if model.downloading {
                    VStack(spacing: 12) {
                        ProgressView().controlSize(.large)
                        Text("Downloading the starter wallpapers…")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(.secondary)
                    }
                } else {
                    VStack(spacing: 6) {
                        Text("No wallpapers here yet")
                            .font(.system(size: 15, weight: .semibold))
                        Text("Drop some pictures into \(model.currentFolder)")
                            .font(.system(size: 12))
                            .foregroundStyle(.secondary)
                        if model.downloadFailed {
                            Text("The starter wallpapers couldn't be downloaded (no internet?). Pyralis tries again next time you open this.")
                                .font(.system(size: 12))
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            } else {
                Coverflow(count: model.cardCount, selected: model.selected, cardWidth: 300, cardHeight: 470,
                          onTap: { model.selected = $0 },
                          onConfirm: { model.selected = $0; model.confirm() }) { index, isCenter in
                    if index < model.items.count {
                        WallpaperCard(wallpaper: model.items[index], isCenter: isCenter, accent: accent,
                                      width: 300, height: 470)
                    } else {
                        SettingsCard(isCenter: isCenter, accent: accent, width: 300, height: 470)
                    }
                }
                .id(model.scopeIndex) // new folder → fresh carousel
            }
        case .themes:
            Coverflow(count: model.themes.count, selected: model.themeIndex, cardWidth: 300, cardHeight: 440,
                      onTap: { model.themeIndex = $0 },
                      onConfirm: { model.themeIndex = $0; model.confirm() }) { index, isCenter in
                let theme = model.themes[index]
                ThemeCard(theme: theme, wallpaper: model.wallpaper(for: theme), isCenter: isCenter,
                          isActive: theme.id == model.store.state.theme && !model.store.state.restored)
            }
        }
    }
}

extension View {
    /// Fades the view in and out (sliding a few points from `offset`; just a fade with Reduce motion).
    /// It keeps its space while hidden, so nothing else moves, and can't be clicked.
    func revealed(_ visible: Bool, from offset: CGFloat) -> some View {
        let slide = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion ? 0 : offset
        return self
            .opacity(visible ? 1 : 0)
            .offset(y: visible ? 0 : slide)
            .allowsHitTesting(visible)
            .animation(.easeInOut(duration: visible ? 0.2 : 0.35), value: visible)
    }
}

// MARK: Cover flow

struct Coverflow<Card: View>: View {
    let count: Int
    let selected: Int
    let cardWidth: CGFloat
    let cardHeight: CGFloat
    let onTap: (Int) -> Void
    let onConfirm: (Int) -> Void
    @ViewBuilder let card: (Int, Bool) -> Card

    /// Only cards near the selected one are drawn, so 1 000 wallpapers cost the same as 10.
    private var visible: [Int] {
        guard count > 0 else { return [] }
        return Array(max(0, selected - 6)...min(count - 1, selected + 6))
    }

    var body: some View {
        ZStack {
            ForEach(visible, id: \.self) { index in
                let distance = index - selected
                card(index, distance == 0)
                    .scaleEffect(Self.scale(distance))
                    .rotation3DEffect(.degrees(Self.angle(distance)), axis: (x: 0, y: 1, z: 0), perspective: 0.55)
                    .offset(x: Self.offset(distance, cardWidth: cardWidth))
                    .opacity(Self.opacity(distance))
                    .zIndex(Double(100 - abs(distance)))
                    .onTapGesture(count: 2) { onConfirm(index) }
                    .onTapGesture { onTap(index) }
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: cardHeight + 60)
        .animation(.spring(response: 0.36, dampingFraction: 0.84), value: selected)
    }

    static func offset(_ distance: Int, cardWidth: CGFloat) -> CGFloat {
        guard distance != 0 else { return 0 }
        return CGFloat(distance.signum()) * (cardWidth * 0.45 + 105 * CGFloat(abs(distance)))
    }

    static func angle(_ distance: Int) -> Double {
        distance == 0 ? 0 : (distance < 0 ? 52 : -52)
    }

    static func scale(_ distance: Int) -> CGFloat {
        distance == 0 ? 1 : max(0.62, 0.86 - 0.05 * CGFloat(abs(distance) - 1))
    }

    /// The selected card and the 3 on each side are fully visible (in full colour); from the 4th on
    /// they fade out. Fully opaque also means the blurred background can't show through them.
    static func opacity(_ distance: Int) -> Double {
        switch abs(distance) {
        case 0...3: return 1
        case 4: return 0.6
        case 5: return 0.3
        default: return 0.1
        }
    }
}

// MARK: Cards

struct WallpaperCard: View {
    let wallpaper: Wallpaper
    let isCenter: Bool
    let accent: Color
    let width: CGFloat
    let height: CGFloat
    @State private var image: NSImage?

    var body: some View {
        ZStack(alignment: .bottomLeading) {
            CardImage(image: image, width: width, height: height)
            if isCenter {
                LinearGradient(colors: [.clear, .black.opacity(0.7)], startPoint: .center, endPoint: .bottom)
                Text(wallpaper.title)
                    .font(.system(size: 17, weight: .bold))
                    .lineLimit(2)
                    .foregroundStyle(.white)
                    .padding(18)
            }
        }
        .frame(width: width, height: height)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(isCenter ? accent : Color.white.opacity(0.08), lineWidth: isCenter ? 2 : 1)
        )
        .shadow(color: .black.opacity(isCenter ? 0.55 : 0.25), radius: isCenter ? 26 : 8, y: 12)
        .task(id: wallpaper.id) {
            image = Thumbnails.shared.cached(wallpaper.url)
            if image == nil { image = await Thumbnails.shared.load(wallpaper.url) }
        }
    }
}

/// The last card in the macOS tab: opens System Settings › Wallpaper, for the live and video
/// wallpapers (Sequoia, Tahoe, aerials…) and ones that aren't downloaded yet.
struct SettingsCard: View {
    let isCenter: Bool
    let accent: Color
    let width: CGFloat
    let height: CGFloat
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let pill = PillColors(scheme)
        VStack(spacing: 14) {
            Image(systemName: "gearshape")
                .font(.system(size: 44, weight: .light))
            Text("More in System Settings")
                .font(.system(size: 17, weight: .bold))
            Text("Download or pick Tahoe, Sequoia, the aerials and more")
                .font(.system(size: 12))
                .foregroundStyle(pill.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 28)
        }
        .foregroundStyle(pill.text)
        .frame(width: width, height: height)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(pill.fill))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(isCenter ? accent : pill.stroke, lineWidth: isCenter ? 2 : 1)
        )
        .shadow(color: .black.opacity(isCenter ? 0.55 : 0.25), radius: isCenter ? 26 : 8, y: 12)
    }
}

struct ThemeCard: View {
    let theme: ThemeDef
    let wallpaper: URL?
    let isCenter: Bool
    let isActive: Bool
    @State private var image: NSImage?

    var body: some View {
        ZStack(alignment: .bottom) {
            if image != nil {
                CardImage(image: image, width: 300, height: 440)
            } else {
                LinearGradient(colors: [Color(hex: theme.surface), Color(hex: theme.background)],
                               startPoint: .top, endPoint: .bottom)
            }
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 8) {
                    Text(theme.name).font(.system(size: 20, weight: .bold))
                    if isActive {
                        Text("CURRENT")
                            .font(.system(size: 9, weight: .heavy))
                            .padding(.horizontal, 7)
                            .padding(.vertical, 3)
                            .background(Capsule().fill(Color(hex: theme.accent)))
                            .foregroundStyle(Color(hex: theme.background))
                    }
                }
                HStack(spacing: 7) {
                    ForEach(theme.swatches, id: \.self) { hex in
                        Circle().fill(Color(hex: hex)).frame(width: 18, height: 18)
                    }
                }
            }
            .foregroundStyle(Color(hex: theme.text))
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(hex: theme.background).opacity(0.9))
        }
        .frame(width: 300, height: 440)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(isCenter ? Color(hex: theme.accent) : Color.white.opacity(0.08), lineWidth: isCenter ? 2 : 1)
        )
        .shadow(color: .black.opacity(isCenter ? 0.55 : 0.25), radius: isCenter ? 26 : 8, y: 12)
        .task(id: wallpaper?.path) {
            guard let wallpaper else { image = nil; return }
            image = Thumbnails.shared.cached(wallpaper)
            if image == nil { image = await Thumbnails.shared.load(wallpaper) }
        }
    }
}

struct CardImage: View {
    let image: NSImage?
    let width: CGFloat
    let height: CGFloat

    var body: some View {
        Group {
            if let image {
                Image(nsImage: image)
                    .resizable()
                    .interpolation(.medium)
                    .scaledToFill()
            } else {
                Rectangle().fill(Color.white.opacity(0.06))
            }
        }
        .frame(width: width, height: height)
        .clipped()
    }
}

// MARK: Top bar and hints

/// Solid pill colours that follow the system theme: dark pills with light text in dark mode,
/// light pills with dark text in light mode. Readable on any wallpaper.
struct PillColors {
    let fill: Color
    let stroke: Color
    let text: Color
    let secondary: Color
    let key: Color

    init(_ scheme: ColorScheme) {
        if scheme == .dark {
            fill = Color(white: 0.12).opacity(0.92)
            stroke = .white.opacity(0.1)
            text = .white.opacity(0.92)
            secondary = .white.opacity(0.62)
            key = .white.opacity(0.13)
        } else {
            fill = Color(white: 0.98).opacity(0.94)
            stroke = .black.opacity(0.08)
            text = .black.opacity(0.85)
            secondary = .black.opacity(0.55)
            key = .black.opacity(0.07)
        }
    }
}

struct ScopeTabs: View {
    @ObservedObject var model: PickerModel
    let accent: Color
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let pill = PillColors(scheme)
        ScrollViewReader { proxy in
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach(Array(model.scopes.enumerated()), id: \.element.id) { index, scope in
                        let active = index == model.scopeIndex
                        if index == 1 || (scope.id == PickerModel.macScopeID && index > 1) {
                            // Separates your current theme | the other themes | macOS's own wallpapers.
                            Capsule().fill(pill.secondary.opacity(0.5))
                                .frame(width: 1.5, height: 14)
                                .padding(.horizontal, 4)
                        }
                        Text(scope.title)
                            .font(.system(size: 12, weight: active ? .semibold : .regular))
                            .padding(.horizontal, 11)
                            .padding(.vertical, 5)
                            .background(Capsule().fill(active ? accent : pill.fill))
                            .overlay(Capsule().strokeBorder(active ? Color.clear : pill.stroke))
                            .foregroundStyle(active ? Color.black : pill.text)
                            .id(scope.id)
                            .onTapGesture { model.selectScope(index) }
                    }
                }
                .padding(.horizontal, 4)
            }
            .frame(maxWidth: 900) // room for all 9 themes on one line
            .onChange(of: model.scopeIndex) { _, newValue in
                guard model.scopes.indices.contains(newValue) else { return }
                withAnimation(.easeOut(duration: 0.2)) {
                    proxy.scrollTo(model.scopes[newValue].id, anchor: .center)
                }
            }
        }
    }
}

struct HintBar: View {
    @ObservedObject var model: PickerModel
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let pill = PillColors(scheme)
        HStack(spacing: 18) {
            hint(["←", "→"], "Navigate", pill)
            hint(["↩"], model.mode == .wallpapers ? "Set wallpaper" : "Apply theme", pill)
            if model.mode == .wallpapers {
                hint(["↑", "↓"], "Folders", pill)
            }
            hint(["R"], "Random", pill)
            hint(["⇥"], model.mode == .wallpapers ? "Themes" : "Wallpapers", pill)
            Text(counter)
                .font(.system(size: 11, weight: .medium).monospacedDigit())
                .foregroundStyle(pill.secondary)
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 10)
        .background(Capsule().fill(pill.fill))
        .overlay(Capsule().strokeBorder(pill.stroke))
        .shadow(color: .black.opacity(0.18), radius: 10, y: 3)
    }

    private var counter: String {
        switch model.mode {
        case .wallpapers: return model.items.isEmpty || model.onSettingsCard ? "" : "\(model.selected + 1) / \(model.items.count)"
        case .themes: return "\(model.themeIndex + 1) / \(model.themes.count)"
        }
    }

    private func hint(_ keys: [String], _ label: String, _ pill: PillColors) -> some View {
        HStack(spacing: 5) {
            ForEach(keys, id: \.self) { KeyCap($0, pill) }
            Text(label).font(.system(size: 12, weight: .medium)).foregroundStyle(pill.text)
        }
    }
}

/// A typo in config.json (or a shortcut that didn't work), so it doesn't go unnoticed.
struct ProblemPill: View {
    let text: String
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let pill = PillColors(scheme)
        HStack(spacing: 7) {
            Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(.yellow)
            Text(text).foregroundStyle(pill.text)
            Text("· flame menu › Open Config File").foregroundStyle(pill.secondary)
        }
        .font(.system(size: 12, weight: .medium))
        .padding(.horizontal, 14)
        .padding(.vertical, 7)
        .background(Capsule().fill(pill.fill))
        .overlay(Capsule().strokeBorder(pill.stroke))
    }
}

struct KeyCap: View {
    let key: String
    let pill: PillColors

    init(_ key: String, _ pill: PillColors) {
        self.key = key
        self.pill = pill
    }

    var body: some View {
        Text(key)
            .font(.system(size: 11, weight: .semibold, design: .rounded))
            .foregroundStyle(pill.text)
            .frame(minWidth: 20, minHeight: 20)
            .padding(.horizontal, 4)
            .background(RoundedRectangle(cornerRadius: 5, style: .continuous).fill(pill.key))
    }
}
