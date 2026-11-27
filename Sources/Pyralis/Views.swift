// What the picker looks like: a soft blur over whatever is on screen (optionally dimmed),
// a 3D "cover flow" carousel of cards, folder tabs at the top and key hints at the bottom.

import AppKit
import SwiftUI

struct OverlayRoot: View {
    @ObservedObject var model: PickerModel

    private var accent: Color {
        Color(hex: model.mode == .themes ? model.highlightedTheme.accent : model.theme.accent)
    }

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
                Group {
                    if model.mode == .wallpapers {
                        ScopeTabs(model: model, accent: accent)
                    } else {
                        Color.clear
                    }
                }
                .frame(height: 30)
                .padding(.top, 64)
                .padding(.horizontal, 56)
                Spacer(minLength: 16)
                content
                Spacer(minLength: 16)
                HintBar(model: model)
                    .padding(.bottom, 56)
            }
        }
        .preferredColorScheme(.dark)
        .animation(.easeOut(duration: 0.2), value: model.mode)
    }

    @ViewBuilder private var content: some View {
        switch model.mode {
        case .wallpapers:
            if model.items.isEmpty {
                if model.loading {
                    ProgressView().controlSize(.large)
                } else {
                    Text("No wallpapers found in \(model.store.config.wallpaperRoot)")
                        .foregroundStyle(.secondary)
                }
            } else {
                Coverflow(count: model.items.count, selected: model.selected, cardWidth: 300, cardHeight: 470,
                          onTap: { model.selected = $0 },
                          onConfirm: { model.selected = $0; model.confirm() }) { index, isCenter in
                    WallpaperCard(wallpaper: model.items[index], isCenter: isCenter, accent: accent,
                                  width: 300, height: 470)
                }
                .id(model.scopeIndex) // new folder → fresh carousel
            }
        case .themes:
            Coverflow(count: ThemeDef.all.count, selected: model.themeIndex, cardWidth: 300, cardHeight: 440,
                      onTap: { model.themeIndex = $0 },
                      onConfirm: { model.themeIndex = $0; model.confirm() }) { index, isCenter in
                let theme = ThemeDef.all[index]
                ThemeCard(theme: theme, wallpaper: model.wallpaper(for: theme), isCenter: isCenter,
                          isActive: theme.id == model.store.state.theme)
            }
        }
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
                    .saturation(distance == 0 ? 1 : 0.3)
                    .brightness(distance == 0 ? 0 : -0.12)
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

    static func opacity(_ distance: Int) -> Double {
        distance == 0 ? 1 : max(0.18, 0.9 - 0.13 * Double(abs(distance)))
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
                VStack(alignment: .leading, spacing: 4) {
                    Text(wallpaper.title)
                        .font(.system(size: 17, weight: .bold))
                        .lineLimit(2)
                    if !wallpaper.topFolder.isEmpty {
                        Text(wallpaper.topFolder)
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(.white.opacity(0.6))
                    }
                }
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

struct ScopeTabs: View {
    @ObservedObject var model: PickerModel
    let accent: Color

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach(Array(model.scopes.enumerated()), id: \.element.id) { index, scope in
                        let active = index == model.scopeIndex
                        Text(scope.title)
                            .font(.system(size: 12, weight: active ? .semibold : .regular))
                            .padding(.horizontal, 11)
                            .padding(.vertical, 5)
                            .background(Capsule().fill(active ? accent : Color.white.opacity(0.08)))
                            // Its own dark base, so it stays readable on bright wallpapers without a dim.
                            .background(Capsule().fill(Color.black.opacity(active ? 0 : 0.3)))
                            .foregroundStyle(active ? Color.black : Color.white.opacity(0.8))
                            .id(scope.id)
                            .onTapGesture { model.selectScope(index) }
                    }
                }
                .padding(.horizontal, 4)
            }
            .frame(maxWidth: 620)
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

    var body: some View {
        HStack(spacing: 18) {
            hint(["←", "→"], "Navigate")
            hint(["↩"], model.mode == .wallpapers ? "Set wallpaper" : "Apply theme")
            if model.mode == .wallpapers {
                hint(["↑", "↓"], "Folders")
            }
            hint(["R"], "Random")
            hint(["⇥"], model.mode == .wallpapers ? "Themes" : "Wallpapers")
            Text(counter)
                .font(.system(size: 11, weight: .medium).monospacedDigit())
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 10)
        .background(Capsule().fill(Color.white.opacity(0.07)))
        // Its own dark base, so it stays readable on bright wallpapers without a dim.
        .background(Capsule().fill(Color.black.opacity(0.35)))
        .overlay(Capsule().strokeBorder(Color.white.opacity(0.08)))
    }

    private var counter: String {
        switch model.mode {
        case .wallpapers: return model.items.isEmpty ? "" : "\(model.selected + 1) / \(model.items.count)"
        case .themes: return "\(model.themeIndex + 1) / \(ThemeDef.all.count)"
        }
    }

    private func hint(_ keys: [String], _ label: String) -> some View {
        HStack(spacing: 5) {
            ForEach(keys, id: \.self) { KeyCap($0) }
            Text(label).font(.system(size: 12)).foregroundStyle(.secondary)
        }
    }
}

struct KeyCap: View {
    let key: String

    init(_ key: String) {
        self.key = key
    }

    var body: some View {
        Text(key)
            .font(.system(size: 11, weight: .semibold, design: .rounded))
            .foregroundStyle(.white.opacity(0.85))
            .frame(minWidth: 20, minHeight: 20)
            .padding(.horizontal, 4)
            .background(RoundedRectangle(cornerRadius: 5, style: .continuous).fill(Color.white.opacity(0.12)))
    }
}
