import SwiftUI

/// What the top bar shows.
enum TopBarMode: Equatable {
    /// A new conversation, resting, its deck open or not.
    case home
    /// The person is writing a new conversation's first question: voice and incognito.
    case composing
    /// A conversation: its title, voice and a menu.
    case conversation(title: String)
}

/// The glass buttons at the top of the screen, 44 pt and 16 pt from the edges.
///
/// The left one is the menu. The right one is the voice button, which grows into a capsule with
/// a second button: incognito while composing, or "⋯" in a conversation, with a new chat and a
/// temporary one.
struct TopBar: View {
    let mode: TopBarMode
    let isIncognito: Bool
    let onLeading: () -> Void
    let onVoice: () -> Void
    let onIncognito: () -> Void
    let onNewChat: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            leadingButton
            Spacer(minLength: 0)
            trailingButtons
        }
        .overlay {
            if case .conversation(let title) = mode, !title.isEmpty {
                Text(title)
                    .font(.system(size: 17, weight: .semibold))
                    .lineLimit(1)
                    .padding(.horizontal, 120)
                    .transition(.blurFade(radius: 6))
                    .id(title)
            } else if isIncognito {
                Label("Temporary chat", systemImage: "eye.slash")
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(Theme.secondaryText)
                    .transition(.blurFade(radius: 6))
            }
        }
        .padding(.horizontal, Theme.screenInset)
        .padding(.bottom, 8)
        .animation(Theme.chromeSpring, value: mode)
        .animation(Theme.chromeSpring, value: isIncognito)
    }

    private var leadingButton: some View {
        Button(action: onLeading) {
            MenuGlyph()
                .frame(width: Theme.topButtonSize, height: Theme.topButtonSize)
                .contentShape(.circle)
        }
        .buttonStyle(.plain)
        .glassEffect(.regular.interactive(), in: .circle)
        .accessibilityLabel("Open sidebar")
        .accessibilityIdentifier("topbar.leading")
    }

    private var trailingButtons: some View {
        HStack(spacing: 0) {
            iconButton("waveform", label: "Voice", id: "topbar.voice", action: onVoice)
            if mode == .composing {
                Button(action: onIncognito) {
                    IncognitoGlyph(isOn: isIncognito)
                        .frame(width: 50, height: Theme.topButtonSize)
                        .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(isIncognito ? "Turn off temporary chat" : "Temporary chat")
                .accessibilityIdentifier("topbar.incognito")
                .transition(.blurFade(radius: 6, scale: 0.4))
            }
            if case .conversation = mode {
                Menu {
                    Button("New chat", systemImage: "square.and.pencil", action: onNewChat)
                    Button("Temporary chat", systemImage: "eye.slash", action: onIncognito)
                } label: {
                    Image(systemName: "ellipsis")
                        .font(.system(size: 17, weight: .medium))
                        .foregroundStyle(Theme.primaryText)
                        .frame(width: 50, height: Theme.topButtonSize)
                        .contentShape(.rect)
                }
                .accessibilityLabel("More")
                .accessibilityIdentifier("topbar.more")
                .transition(.blurFade(radius: 6, scale: 0.4))
            }
        }
        .frame(minWidth: Theme.topButtonSize, minHeight: Theme.topButtonSize)
        .glassEffect(.regular.interactive(), in: .capsule)
    }

    private func iconButton(_ systemName: String, label: String, id: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 17, weight: .medium))
                .foregroundStyle(Theme.primaryText)
                .frame(width: mode == .home ? Theme.topButtonSize : 50, height: Theme.topButtonSize)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
        .accessibilityIdentifier(id)
    }
}

/// The reference's menu icon: two lines, the lower one shorter.
///
/// Filled with the label colour itself: a hierarchical style such as `.primary` turns vibrant
/// on glass, which washes lines this thin out to grey.
struct MenuGlyph: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            Capsule().fill(Color(uiColor: .label)).frame(width: 19, height: 2.4)
            Capsule().fill(Color(uiColor: .label)).frame(width: 12, height: 2.4)
        }
        .frame(width: 19, height: 18)
    }
}

/// A hat over glasses: the temporary chat's icon, filled while it is on.
struct IncognitoGlyph: View {
    let isOn: Bool

    var body: some View {
        Canvas { context, size in
            let w = size.width, h = size.height
            var hat = Path()
            hat.move(to: CGPoint(x: w * 0.30, y: h * 0.20))
            hat.addLine(to: CGPoint(x: w * 0.70, y: h * 0.20))
            hat.addLine(to: CGPoint(x: w * 0.78, y: h * 0.46))
            hat.addLine(to: CGPoint(x: w * 0.22, y: h * 0.46))
            hat.closeSubpath()
            var brim = Path()
            brim.move(to: CGPoint(x: w * 0.06, y: h * 0.50))
            brim.addLine(to: CGPoint(x: w * 0.94, y: h * 0.50))
            let left = Path(ellipseIn: CGRect(x: w * 0.12, y: h * 0.60, width: w * 0.30, height: h * 0.30))
            let right = Path(ellipseIn: CGRect(x: w * 0.58, y: h * 0.60, width: w * 0.30, height: h * 0.30))
            var bridge = Path()
            bridge.move(to: CGPoint(x: w * 0.42, y: h * 0.72))
            bridge.addQuadCurve(to: CGPoint(x: w * 0.58, y: h * 0.72), control: CGPoint(x: w * 0.5, y: h * 0.64))
            let stroke = StrokeStyle(lineWidth: 1.6, lineCap: .round, lineJoin: .round)
            if isOn { context.fill(hat, with: .foreground) }
            context.stroke(hat, with: .foreground, style: stroke)
            context.stroke(brim, with: .foreground, style: stroke)
            context.stroke(left, with: .foreground, style: stroke)
            context.stroke(right, with: .foreground, style: stroke)
            context.stroke(bridge, with: .foreground, style: stroke)
        }
        .frame(width: 22, height: 20)
        .foregroundStyle(Theme.primaryText)
    }
}
