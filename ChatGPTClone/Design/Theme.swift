import StreamAgentsUI
import SwiftUI
import UIKit

/// Colors, sizes and motion shared by the screens. The sizes were measured on the reference
/// recording (1179 px wide, @3x), in points.
enum Theme {
    // MARK: Colors

    static let background = Color(UIColor { $0.userInterfaceStyle == .dark ? .init(white: 0.08, alpha: 1) : .init(white: 0.985, alpha: 1) })
    static let card = Color(UIColor { $0.userInterfaceStyle == .dark ? .init(white: 0.14, alpha: 1) : .white })
    /// A card's 1 pt edge, which shows where a card lies over the one under it. The deck's
    /// cards take it, and the rest of their look, from `applyAgentsAppearance()`.
    static let cardBorder = Color(UIColor { $0.userInterfaceStyle == .dark ? .init(white: 1, alpha: 0.1) : .init(white: 0, alpha: 0.11) })
    static let pill = Color(UIColor { $0.userInterfaceStyle == .dark ? .init(white: 1, alpha: 0.12) : .init(white: 0, alpha: 0.07) })
    static let iconCircle = Color(UIColor { $0.userInterfaceStyle == .dark ? .init(white: 1, alpha: 0.1) : .init(white: 0, alpha: 0.05) })
    /// The person's bubble: pale blue with dark teal words, as in the reference.
    static let userBubble = UIColor { $0.userInterfaceStyle == .dark ? .init(red: 0.05, green: 0.2, blue: 0.29, alpha: 1) : .init(red: 0.898, green: 0.961, blue: 0.996, alpha: 1) }
    static let userBubbleText = UIColor { $0.userInterfaceStyle == .dark ? .init(red: 0.78, green: 0.91, blue: 1, alpha: 1) : .init(red: 0.086, green: 0.435, blue: 0.6, alpha: 1) }
    /// Send and stop: the reference's bright blue.
    static let accent = Color(red: 0.004, green: 0.608, blue: 1)
    static let primaryText = Color.primary
    static let secondaryText = Color(UIColor { $0.userInterfaceStyle == .dark ? .init(white: 1, alpha: 0.6) : .init(white: 0, alpha: 0.55) })
    static let newChatBlue = Color(red: 0.0, green: 0.48, blue: 1.0)

    // MARK: Sizes

    /// The circular buttons at the top: 44 pt, 16 pt from the edges.
    static let topButtonSize: CGFloat = 44
    static let screenInset: CGFloat = 16
    /// The deck's cards: 21 pt from the edges, 26 pt corners.
    static let cardInset: CGFloat = 20
    static let cardRadius: CGFloat = 26
    /// The resting composer: a 46 pt capsule, 20 pt from the edges.
    static let composerHeight: CGFloat = 46
    static let composerInset: CGFloat = 20
    /// The focused composer: a two-row card 12 pt from the edges.
    static let composerFocusedInset: CGFloat = 12
    static let composerFocusedRadius: CGFloat = 26

    // MARK: Motion

    /// The whole home moving between centred and top: softer, so it lands after the cards.
    static let homeSpring = Animation.spring(response: 0.44, dampingFraction: 0.88)
    /// The glass menu growing out of "+" and folding back into it, fitted to the reference
    /// frame by frame: opening runs about 1% past the panel and settles, closing does not.
    static let menuOpen = Animation.spring(response: 0.28, dampingFraction: 0.78)
    static let menuClose = Animation.spring(response: 0.27, dampingFraction: 0.92)
    /// The composer turning into its focused card with the keyboard.
    static let composerSpring = Animation.spring(response: 0.42, dampingFraction: 0.86)
    /// The sidebar's blur in and out: three or four frames in the recording, with no bounce.
    static let sidebarSpring = Animation.spring(response: 0.32, dampingFraction: 1)
    /// The sidebar going: quicker than it comes, gone in three or four frames of the recording.
    static let sidebarCloseSpring = Animation.spring(response: 0.2, dampingFraction: 1)
    /// Small chrome changes: buttons swapping, the tab pill sliding.
    static let chromeSpring = Animation.spring(response: 0.32, dampingFraction: 0.86)

    /// Colors and fonts of the SDK's conversation views, set once at launch on the main actor.
    @MainActor
    static func applyAgentsAppearance() {
        let colors = AIAppearance.shared.colors
        colors.userMessageBackground = userBubble
        colors.userMessageText = userBubbleText
        colors.assistantMessageText = .label
        colors.messageAction = .secondaryLabel
        colors.composerBackground = .clear
        colors.composerBorder = .clear
        colors.composerIcon = .label
        colors.composerPlaceholder = .secondaryLabel
        colors.composerSendButtonBackground = UIColor(accent)
        colors.composerSendButtonIcon = .white
        colors.reasoningShimmer = .label
        colors.toolCallAccent = .label
        colors.conversationScrollButtonBackground = .systemBackground
        // The home deck's cards, as measured on the reference.
        colors.suggestionCardBackground = UIColor(card)
        colors.suggestionCardBorder = UIColor(cardBorder)
        colors.suggestionCardTitle = .label
        colors.suggestionCardText = .label
        colors.suggestionCardPreviewText = UIColor(secondaryText)
        colors.suggestionCardHighlight = UIColor(secondaryText)
        colors.suggestionCardActionText = .label
        colors.suggestionCardActionBorder = UIColor { $0.userInterfaceStyle == .dark ? .init(white: 1, alpha: 0.14) : .init(white: 0, alpha: 0.154) }
        colors.suggestionCardActionPressedBackground = UIColor(pill)
        let fonts = AIAppearance.shared.fonts
        fonts.userMessage = .system(size: 17)
        fonts.composerInput = .system(size: 17)
        fonts.messageAction = .system(size: 15)
        fonts.suggestionCardTitle = .system(size: 17, weight: .semibold)
        fonts.suggestionCardText = .system(size: 17)
        fonts.suggestionCardAction = .system(size: 16, weight: .medium)
        fonts.suggestionCardPreviewTitle = .system(size: 16, weight: .semibold)
        fonts.suggestionCardPreviewText = .system(size: 16)
        reasoningHeader = (colors.reasoningTitle, colors.reasoningShimmer)
    }

    /// The SDK's reasoning header as set at launch: its words and icons, and its bar and
    /// shimmer.
    @MainActor private static var reasoningHeader: (title: UIColor, shimmer: UIColor)?

    /// Shows the SDK's reasoning header, or draws it clear. On Instant, ChatGPT shows no
    /// reasoning, and while a reply has nothing to show yet, a dot rather than "Thinking…". The
    /// list draws that header itself, with no slot to replace it, so on Instant it is drawn
    /// clear and the conversation's footer draws the dot over its place. Instant hides every
    /// reply's reasoning anyway.
    @MainActor
    static func showsReasoningHeader(_ shows: Bool) {
        guard let header = reasoningHeader else { return }
        let colors = AIAppearance.shared.colors
        colors.reasoningTitle = shows ? header.title : .clear
        colors.reasoningShimmer = shows ? header.shimmer : .clear
    }
}

/// A blur that SwiftUI can animate in and out with an opacity: the "blur replace" the reference
/// uses for every content swap.
struct BlurFade: ViewModifier {
    let active: Bool
    var radius: CGFloat = 8
    var scale: CGFloat = 1

    func body(content: Content) -> some View {
        content
            .blur(radius: active ? radius : 0)
            .opacity(active ? 0 : 1)
            .scaleEffect(active ? scale : 1)
    }
}

extension AnyTransition {
    /// Content that blurs and fades away, or sharpens and fades in.
    static func blurFade(radius: CGFloat = 8, scale: CGFloat = 1) -> AnyTransition {
        .modifier(active: BlurFade(active: true, radius: radius, scale: scale), identity: BlurFade(active: false))
    }
}

/// What scrolls under a bar fades into the screen's background, as in the reference: solid
/// from the screen's edge to the middle of the bar's first control, then a short fade.
struct BarFade: View {
    let edge: VerticalEdge

    var body: some View {
        let solid = Theme.background
        let clear = Theme.background.opacity(0)
        LinearGradient(
            stops: edge == .bottom
                ? [.init(color: clear, location: 0), .init(color: solid, location: 0.3)]
                : [.init(color: solid, location: 0.6), .init(color: clear, location: 1)],
            startPoint: .top,
            endPoint: .bottom
        )
        // The fade starts a little before the bar.
        .padding(edge == .bottom ? .top : .bottom, -16)
        .ignoresSafeArea(edges: edge == .bottom ? .bottom : .top)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
