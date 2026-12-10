import SwiftUI

/// How the home deck rests: folded into a stack, or open as a list.
enum DeckForm {
    case stack, list
}

/// The home screen's suggestions: a stack of one compact card with another peeking out below,
/// which opens into a list of full cards.
///
/// One `progress`, from 0 for the stack to 1 for the list, places every card, so a finger can
/// hold the deck anywhere between, as in the reference, and a tap springs it the same way. As it
/// opens, every card grows from its compact height to its full one, showing its content from
/// the top, and the cards below fan out from behind the first, each tucked a little under the
/// one above, less and less until they hang apart in the list. Closing runs the same backwards.
struct CardDeck: View {
    let cards: [HomeCard]
    let form: DeckForm
    let progress: CGFloat
    /// The first card's compact height, which the home screen measures to centre the stack.
    let compactHeight: CGFloat
    let onCompactHeight: (CGFloat) -> Void
    let onExpand: () -> Void
    let onAsk: (HomeCard) -> Void

    @State private var isPressed = false

    /// How far the card behind shows below the first in the stack.
    static let peek: CGFloat = 11

    /// The stack's height: the compact first card and the card peeking out below it.
    static func stackHeight(compact: CGFloat) -> CGFloat { compact + peek }

    var body: some View {
        DeckLayout(progress: progress, compactHeight: compactHeight) {
            ForEach(Array(cards.enumerated()), id: \.element.id) { index, card in
                DeckCard(
                    card: card,
                    depth: index,
                    progress: progress,
                    onCompactHeight: onCompactHeight
                ) {
                    onAsk(card)
                }
                .zIndex(Double(cards.count - index))
            }
        }
        .environment(\.deckPressed, isPressed)
        .contentShape(Rectangle())
        .overlay {
            // While stacked, the whole deck is one button that opens it.
            if form == .stack {
                Button(action: onExpand) {
                    Color.clear.contentShape(Rectangle())
                }
                .buttonStyle(DeckTapStyle(isPressed: $isPressed))
                .accessibilityLabel("Show suggestions")
                .accessibilityIdentifier("deck.expand")
            }
        }
        .animation(Theme.chromeSpring, value: isPressed)
    }
}

/// Where the cards are at a given progress, as measured against the reference: each card goes
/// evenly from where it is in the stack to where it is in the list, top and height alike. In the
/// stack every card is compact, the first in front and the rest behind it, 11 pt lower; in the
/// list each is full height, 18 pt under the one above. So on the way the cards below the first
/// hang tucked under the card above, less and less until they come apart near the end, as in
/// the reference.
enum DeckMorph {
    static let spacing: CGFloat = 18

    /// The share of the way from `start` to `end` that `value` is, held between 0 and 1.
    static func ramp(_ value: CGFloat, _ start: CGFloat, _ end: CGFloat) -> CGFloat {
        min(1, max(0, (value - start) / (end - start)))
    }

    /// Each card's top and height, given each one's full height.
    static func frames(progress: CGFloat, compact: CGFloat, full: [CGFloat]) -> [(y: CGFloat, height: CGFloat)] {
        let progress = min(1, max(0, progress))
        var listBottom: CGFloat = 0
        return full.enumerated().map { index, height in
            let height = max(height, compact)
            let stackY: CGFloat = index == 0 ? 0 : CardDeck.peek
            let listY: CGFloat = index == 0 ? 0 : listBottom + spacing
            listBottom = listY + height
            return (stackY + (listY - stackY) * progress, compact + (height - compact) * progress)
        }
    }
}

/// Places the cards where `DeckMorph` says, frame by frame as the progress springs.
private struct DeckLayout: Layout {
    var progress: CGFloat
    var compactHeight: CGFloat

    var animatableData: CGFloat {
        get { progress }
        set { progress = newValue }
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.replacingUnspecifiedDimensions().width
        let frames = frames(width: width, subviews: subviews)
        return CGSize(width: width, height: frames.map { $0.y + $0.height }.max() ?? 0)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let frames = frames(width: bounds.width, subviews: subviews)
        for (subview, frame) in zip(subviews, frames) {
            subview.place(
                at: CGPoint(x: bounds.minX, y: bounds.minY + frame.y),
                proposal: ProposedViewSize(width: bounds.width, height: frame.height)
            )
        }
    }

    private func frames(width: CGFloat, subviews: Subviews) -> [(y: CGFloat, height: CGFloat)] {
        // A card with no height proposed is as tall as its full content.
        let full = subviews.map { $0.sizeThatFits(ProposedViewSize(width: width, height: nil)).height }
        return DeckMorph.frames(progress: progress, compact: compactHeight, full: full)
    }
}

/// One card of the deck, as far open as the deck: it holds both its compact and its full content,
/// cut to the height the deck gives it, and fades from one to the other as it grows.
private struct DeckCard: View, Animatable {
    let card: HomeCard
    let depth: Int
    var progress: CGFloat
    let onCompactHeight: (CGFloat) -> Void
    let onAsk: () -> Void

    var animatableData: CGFloat {
        get { progress }
        set { progress = newValue }
    }

    @Environment(\.deckPressed) private var isPressed

    private var isOpen: Bool { progress > 0.999 }

    /// The full content, as measured against the reference. The first card's comes in quickly
    /// a quarter of the way open, just after its compact content has gone, leaving it blank for
    /// a moment; the cards below show theirs faintly at first, darkening evenly as they open.
    private var fullOpacity: CGFloat {
        depth == 0 ? DeckMorph.ramp(progress, 0.25, 0.345) : DeckMorph.ramp(progress, 0.24, 0.95)
    }

    /// The compact content: the first card's goes slowly over the first quarter; the cards
    /// below show only a trace of theirs, where they come out from under the card above.
    private var compactOpacity: CGFloat {
        depth == 0 ? 1 - DeckMorph.ramp(progress, 0.02, 0.25) : 0.12 * (1 - DeckMorph.ramp(progress, 0.18, 0.25))
    }

    /// The cards below the first are narrower in the stack, and widen as the deck opens.
    private var stackedScale: CGFloat { depth == 0 ? 1 : 0.955 + 0.045 * min(1, max(0, progress)) }

    /// In the stack the cards after the second are right behind it. As in the reference, the
    /// third shows only as a trace under the second while the deck is closed, and comes out
    /// below it as soon as the deck starts to open; the rest come in late, once it is half open.
    private var stackedOpacity: CGFloat {
        switch depth {
        case 0, 1: return 1
        case 2: return 0.3 + 0.7 * DeckMorph.ramp(progress, 0.03, 0.15)
        default: return DeckMorph.ramp(progress, 0.5, 0.9)
        }
    }

    var body: some View {
        ZStack(alignment: .top) {
            FullCardContent(card: card, isActive: isOpen, onAsk: onAsk)
                .fixedSize(horizontal: false, vertical: true)
                .opacity(fullOpacity)
                .blur(radius: depth == 0 ? (1 - fullOpacity) * 2 : 0)
                .allowsHitTesting(isOpen)
                .accessibilityHidden(!isOpen)
            CompactCardContent(card: card)
                .fixedSize(horizontal: false, vertical: true)
                .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { height in
                    if depth == 0 { onCompactHeight(height) }
                }
                .opacity(compactOpacity)
                .blur(radius: depth == 0 ? (1 - compactOpacity) * 2 : 0)
                .accessibilityHidden(true)
        }
        // As tall as the deck makes it, its content running on below and cut off; with no
        // height given, as tall as its full content.
        .frame(maxWidth: .infinity, minHeight: 0, maxHeight: .infinity, alignment: .top)
        .clipShape(.rect(cornerRadius: Theme.cardRadius, style: .continuous))
        .background {
            RoundedRectangle(cornerRadius: Theme.cardRadius, style: .continuous)
                .fill(Theme.card)
                .shadow(color: .black.opacity(depth == 0 ? 0.06 : 0.035 + 0.025 * progress), radius: 10, y: 4)
        }
        .overlay {
            RoundedRectangle(cornerRadius: Theme.cardRadius, style: .continuous)
                .strokeBorder(Theme.cardBorder, lineWidth: 1)
        }
        .scaleEffect(stackedScale, anchor: .bottom)
        .opacity(stackedOpacity)
        .scaleEffect(depth == 0 && isPressed && progress == 0 ? 0.97 : 1)
        .accessibilityElement(children: isOpen ? .contain : .ignore)
        .accessibilityLabel(card.title)
    }
}

/// The front card of the stack: the emoji, the title, and the first line of the body fading out
/// at the edge.
private struct CompactCardContent: View {
    let card: HomeCard

    var body: some View {
        HStack(spacing: 16) {
            Text(card.emoji)
                .font(.system(size: 30))
                .frame(width: 34, height: 38)
            VStack(alignment: .leading, spacing: 3) {
                Text(card.title)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(Theme.primaryText)
                    .lineLimit(1)
                // One line of the body that runs past the card and fades out at its edge. The
                // line is drawn over a one-line placeholder, so its full width never widens the
                // card.
                Text(verbatim: " ")
                    .font(.system(size: 16))
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .overlay(alignment: .leading) {
                        Text(card.body)
                            .font(.system(size: 16))
                            .foregroundStyle(Theme.secondaryText)
                            .lineLimit(1)
                            .fixedSize()
                    }
                    .clipped()
                    .mask {
                        LinearGradient(
                            stops: [.init(color: .black, location: 0.82), .init(color: .clear, location: 1)],
                            startPoint: .leading, endPoint: .trailing)
                    }
                    .accessibilityHidden(true)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 13)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// A card of the open deck: the title beside the emoji, the whole body, and the button that
/// asks the agent.
private struct FullCardContent: View {
    let card: HomeCard
    /// Whether the deck is open, so the button can be used. The content is there all the time,
    /// so the deck knows its height, and only names its button while it can be pressed: UI
    /// automation finds a named view even when accessibility hides it.
    let isActive: Bool
    let onAsk: () -> Void

    /// The reference's lines, in the title as in the body, are 24 pt apart.
    private static let lineSpacing: CGFloat = 3.7

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .center, spacing: 12) {
                Text(card.title)
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(Theme.primaryText)
                    .lineSpacing(Self.lineSpacing)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
                Text(card.emoji)
                    .font(.system(size: 34))
                    .frame(width: 40, height: 40)
            }
            highlightedBody
                .font(.system(size: 17))
                .foregroundStyle(Theme.primaryText)
                .lineSpacing(Self.lineSpacing)
                .fixedSize(horizontal: false, vertical: true)
            Button(action: onAsk) {
                Text(card.actionTitle)
                    .font(.system(size: 16, weight: .medium))
                    .foregroundStyle(Theme.primaryText)
                    .frame(maxWidth: .infinity, minHeight: 42)
                    .contentShape(Capsule())
            }
            .buttonStyle(CardActionStyle())
            .accessibilityIdentifier(isActive ? "deck.action.\(card.id)" : "")
        }
        .padding(.horizontal, 20)
        .padding(.top, 20)
        .padding(.bottom, 19)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// The body, with its highlight underlined with dots, as the reference marks what it read.
    private var highlightedBody: Text {
        guard let range = card.body.range(of: card.highlight) else { return Text(card.body) }
        let before = String(card.body[..<range.lowerBound])
        let after = String(card.body[range.upperBound...])
        let highlight = Text(card.highlight).underline(true, pattern: .dot, color: Theme.secondaryText)
        return Text("\(before)\(highlight)\(after)")
    }
}

/// The outlined capsule button of a full card.
private struct CardActionStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background(Capsule().fill(configuration.isPressed ? Theme.pill : .clear))
            .overlay(Capsule().strokeBorder(Theme.cardBorder.opacity(1.4), lineWidth: 1))
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .animation(Theme.chromeSpring, value: configuration.isPressed)
    }
}

/// Opens the stack on a tap, and presses the front card in while it is held still. A finger
/// that moves the stack and lets go over it is a drag, not a tap, so it doesn't open it too.
private struct DeckTapStyle: PrimitiveButtonStyle {
    @Binding var isPressed: Bool

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            // One touch is the press and the tap: a tap is a touch let go where it began on
            // the screen. (SwiftUI's tap gesture still fires after a finger has moved some way,
            // and the stack follows the finger, so it is measured on the screen, not the card.)
            .gesture(
                DragGesture(minimumDistance: 0, coordinateSpace: .global)
                    .onChanged { value in isPressed = Self.isStill(value) }
                    .onEnded { value in
                        isPressed = false
                        if Self.isStill(value) { configuration.trigger() }
                    }
            )
    }

    private static func isStill(_ value: DragGesture.Value) -> Bool {
        abs(value.translation.width) < 10 && abs(value.translation.height) < 10
    }
}

private struct DeckPressedEnvironmentKey: EnvironmentKey {
    static let defaultValue = false
}

extension EnvironmentValues {
    fileprivate var deckPressed: Bool {
        get { self[DeckPressedEnvironmentKey.self] }
        set { self[DeckPressedEnvironmentKey.self] = newValue }
    }
}
