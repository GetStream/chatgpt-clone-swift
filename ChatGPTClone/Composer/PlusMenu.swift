import SwiftUI

/// The glass menu that grows out of the composer's "+": Camera, Photos, Files and Plugins.
///
/// As in the reference, the "+" itself becomes the menu. Opening, the glass shows already more
/// than a third of the way from a 44 pt circle on the button to the 280 × 294 pt panel and grows
/// the rest, a little past it. Closing, the panel shrinks back whole into a circle on the "+",
/// which shows again as the circle goes. Both ways the rows grow and shrink with the glass and
/// are as opaque as it is far out, so they fade in and out smoothly with it. Sizes are the
/// reference's: 34 pt corners, rows 24 pt apart.
///
/// Its bottom-leading corner goes 8 pt left of and 6 pt below the composer's.
struct PlusMenu: View {
    let isOpen: Bool
    let onSelect: (PlusMenuItem) -> Void

    static let size = CGSize(width: 280, height: 294)

    /// Where the "+" is inside the panel: 23 pt in from the composer's corner.
    static let plusCenter = CGPoint(x: 31, y: size.height - 29)

    var body: some View {
        ZStack {
            if isOpen {
                rows
                    .transition(MorphFromPlusTransition())
            }
        }
    }

    private var rows: some View {
        VStack(alignment: .leading, spacing: 24) {
            ForEach(PlusMenuItem.allCases) { item in
                Button {
                    onSelect(item)
                } label: {
                    HStack(spacing: 20) {
                        Image(systemName: item.icon)
                            .font(.system(size: 19, weight: .regular))
                            .foregroundStyle(Theme.primaryText)
                            .frame(width: 44, height: 44)
                            .background(Circle().fill(Theme.iconCircle))
                        Text(item.title)
                            .font(.system(size: 20))
                            .foregroundStyle(Theme.primaryText)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(.rect)
                }
                .buttonStyle(MenuRowStyle())
                .accessibilityIdentifier("plus.\(item.rawValue)")
            }
        }
        .padding(.horizontal, 24)
    }
}

/// Grows the menu out of the "+" and folds it back, with one `MorphFromPlus`, which knows from
/// the phase which way it goes: opening until the menu starts to go. Closing it while it opens
/// goes on from where it is.
private struct MorphFromPlusTransition: Transition {
    func body(content: Content, phase: TransitionPhase) -> some View {
        content.modifier(MorphFromPlus(
            progress: phase == .willAppear ? MorphFromPlus.openingStart : phase.isIdentity ? 1 : 0,
            isOpening: phase != .didDisappear
        ))
    }
}

/// The menu `progress` of the way out of the "+": at 0 a glass circle on the button, at 1 the
/// whole panel. The glass is drawn here rather than by the menu, so its shape can morph.
private struct MorphFromPlus: ViewModifier, Animatable {
    var progress: Double
    let isOpening: Bool

    var animatableData: Double {
        get { progress }
        set { progress = newValue }
    }

    /// Opening starts from a panel 38% of the way out, as the reference's first frame shows.
    static let openingStart = 0.38

    private static func ramp(_ value: Double, _ start: Double, _ end: Double) -> Double {
        min(1, max(0, (value - start) / (end - start)))
    }

    func body(content: Content) -> some View {
        let full = CGRect(origin: .zero, size: PlusMenu.size)
        let center = PlusMenu.plusCenter
        let button = CGRect(x: center.x - 22, y: center.y - 22, width: 44, height: 44)
        // The opening spring runs past 1, and the glass with it.
        let glass = button.interpolated(to: full, progress)
        let settled = min(max(progress, 0), 1)
        let scale = min(glass.width / full.width, glass.height / full.height)
        // The rows are as opaque as the panel is far out, as measured in the reference; when
        // opening, they start a little behind it.
        let rowsOpacity = isOpening ? Self.ramp(progress, 0.1, 1) : settled
        // The glass is there at once when opening; closing, the circle it ends as goes last,
        // as the "+" comes back.
        let glassOpacity = isOpening ? 1 : Self.ramp(progress, 0, 0.04)

        content
            .frame(width: full.width, height: full.height, alignment: .leading)
            // The rows fill the glass as it grows, centred in it.
            .scaleEffect(scale, anchor: .topLeading)
            .offset(x: glass.midX - full.width * scale / 2, y: glass.midY - full.height * scale / 2)
            .opacity(rowsOpacity)
            .background(alignment: .topLeading) {
                Color.clear
                    .frame(width: glass.width, height: glass.height)
                    .glassEffect(.regular, in: .rect(cornerRadius: 22 + 12 * settled, style: .continuous))
                    // The shadow shrinks with the glass, so the small panel doesn't sit in a wide one.
                    .shadow(color: .black.opacity(0.1 * settled), radius: 30 * scale, y: 12 * scale)
                    .offset(x: glass.minX, y: glass.minY)
                    .opacity(glassOpacity)
            }
            .frame(width: full.width, height: full.height, alignment: .topLeading)
    }
}

private extension CGRect {
    /// The rectangle `fraction` of the way from this one to `other`; past 1, beyond it.
    func interpolated(to other: CGRect, _ fraction: Double) -> CGRect {
        let f = CGFloat(fraction)
        return CGRect(
            x: minX + (other.minX - minX) * f,
            y: minY + (other.minY - minY) * f,
            width: max(0, width + (other.width - width) * f),
            height: max(0, height + (other.height - height) * f)
        )
    }
}

private struct MenuRowStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .opacity(configuration.isPressed ? 0.55 : 1)
            .scaleEffect(configuration.isPressed ? 0.98 : 1, anchor: .leading)
            .animation(Theme.chromeSpring, value: configuration.isPressed)
    }
}
