import SwiftUI

/// A new conversation before anything is asked: the greeting and the deck of suggestions,
/// centred between the top bar and the composer.
///
/// Opening the deck moves everything to the top and lets it scroll under the composer; closing
/// it folds the cards back and settles the stack in the middle again. While the person writes,
/// the deck blurs away and the greeting stays centred in what the keyboard leaves.
///
/// Both go by hand too, as in the reference, and the deck follows the finger the whole way:
/// moving the stack up opens it under the finger, and pulling the open deck down past its top
/// closes it, either way as far as the finger has gone, back and forth, until it lets go. Then
/// the deck opens or closes from there, at the speed the finger had.
struct HomeView: View {
    let cards: [HomeCard]
    let deck: DeckForm
    let isComposing: Bool
    /// Whether something is written: as in the reference, the greeting goes with the first
    /// letter.
    let hasDraft: Bool
    /// The deck opened, by a tap or, if true, by hand.
    let onExpand: (_ byHand: Bool) -> Void
    /// The deck closed by hand. (The X closes it from the top bar.)
    let onCollapse: (_ byHand: Bool) -> Void
    let onAsk: (HomeCard) -> Void

    @State private var scrollPosition = ScrollPosition(edge: .top)
    /// The height the scroll view shows between the bars, and above the keyboard.
    @State private var visibleHeight: CGFloat = 0
    /// How far the open deck's scroll view is stretched down past its top.
    @State private var pull: CGFloat = 0
    /// Whether the open deck's scroll view is at its top, or past it.
    @State private var isAtTop = true
    /// How far open a finger holds the deck, and then lets it settle; nil when the deck's form
    /// says where it is.
    @State private var heldProgress: CGFloat?
    /// Counts the hand's changes, so an older one settling doesn't end a newer one.
    @State private var handChange = 0
    @State private var isDragging = false
    /// Where the finger was, in its drag, when the open deck reached its top: only how far it
    /// goes past that pulls the deck closed.
    @State private var pullStart: CGFloat?
    /// How far the deck is moved past fully open or fully closed: a little, against resistance.
    @State private var overshoot: CGFloat = 0
    @State private var greetingHeight: CGFloat = 0
    @State private var compactHeight: CGFloat = 67

    private static let spacing: CGFloat = 24
    /// Where the open list starts, below the top bar: the greeting's words 134 pt from the top
    /// of the screen, as in the reference.
    private static let listTop: CGFloat = 18

    private var isExpanded: Bool { deck == .list }

    /// How far open the deck is, from 0 for the stack to 1 for the list.
    private var progress: CGFloat { heldProgress ?? (deck == .stack ? 0 : 1) }

    /// Where the greeting is with the stack centred.
    private var stackTop: CGFloat {
        let height = greetingHeight + Self.spacing + CardDeck.stackHeight(compact: compactHeight)
        return max(Self.listTop, (visibleHeight - height) / 2)
    }

    /// How far the greeting goes between the stack and the list: the finger's way, one to one.
    private var travel: CGFloat { max(1, stackTop - Self.listTop) }

    var body: some View {
        // The scroll view fills the screen, under the bars, so the open deck fades out beneath
        // the composer with the soft scroll edge, as in the reference.
        ScrollView {
            VStack(spacing: Self.spacing) {
                Greeting()
                    .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { greetingHeight = $0 }
                    .opacity(hasDraft ? 0 : 1)
                    .animation(.easeOut(duration: 0.12), value: hasDraft)
                if !isComposing {
                    CardDeck(
                        cards: cards,
                        form: deck,
                        progress: progress,
                        compactHeight: compactHeight,
                        onCompactHeight: { compactHeight = $0 },
                        onExpand: { onExpand(false) },
                        onAsk: onAsk
                    )
                    .transition(.blurFade(radius: 10, scale: 0.97))
                }
            }
            .padding(.horizontal, Theme.cardInset)
            // Writing centres the greeting in what the keyboard leaves; otherwise the deck's
            // progress places everything, at rest as under a finger.
            .padding(.top, isComposing ? 0 : stackTop + (Self.listTop - stackTop) * progress)
            .padding(.bottom, isExpanded ? 24 : 0)
            .frame(maxWidth: .infinity, minHeight: visibleHeight, alignment: isComposing ? .center : .top)
            .animation(isExpanded ? Theme.deckOpenSpring : Theme.homeSettleSpring, value: isExpanded)
            .animation(Theme.composerSpring, value: isComposing)
            .offset(y: overshoot)
            // Past its top, the open deck moves by closing under the finger, so the scroll
            // view's own stretch is undone here, frame by frame, also as it springs back after.
            // The content rests at zero in the scroll view's space.
            .visualEffect { content, proxy in
                content.offset(y: -max(0, proxy.frame(in: .scrollView).minY))
            }
        }
        .onScrollGeometryChange(for: ScrollMetrics.self) { geometry in
            ScrollMetrics(geometry)
        } action: { _, metrics in
            visibleHeight = metrics.visibleHeight
            pull = metrics.pull
            isAtTop = metrics.isAtTop
        }
        .simultaneousGesture(stackLift, isEnabled: deck == .stack && !isComposing)
        .simultaneousGesture(listPull, isEnabled: deck == .list && !isComposing)
        .scrollPosition($scrollPosition)
        .scrollDisabled(!isExpanded)
        .scrollIndicators(.hidden)
        .onChange(of: deck) { _, form in
            let resting: CGFloat = form == .list ? 1 : 0
            let spring = form == .list ? Theme.deckOpenSpring : Theme.homeSettleSpring
            // A tap, or the X, while the deck settles after a finger moves it on from there.
            if let held = heldProgress, held != resting {
                handChange += 1
                withAnimation(spring) {
                    heldProgress = nil
                    overshoot = 0
                }
            }
            if form == .stack {
                withAnimation(Theme.homeSettleSpring) { scrollPosition.scrollTo(edge: .top) }
            }
        }
    }

    /// A finger on the stack: moving up opens it as far as the finger goes, with the greeting
    /// under it; going down, the stack barely follows.
    private var stackLift: some Gesture {
        DragGesture(minimumDistance: 12)
            .onChanged { value in
                beginHandChange()
                let up = -value.translation.height
                heldProgress = min(1, max(0, up / travel))
                overshoot = up > travel
                    ? -Self.resisted(up - travel, limit: 60)
                    : (up < 0 ? Self.resisted(-up, limit: 30) : 0)
            }
            .onEnded { value in
                isDragging = false
                let up = -value.translation.height
                let projected = -value.predictedEndTranslation.height
                let opens = up > 0 && (up > travel * 0.4 || projected > travel * 0.6)
                settle(open: opens, speed: -value.velocity.height / travel)
                if opens { onExpand(true) }
            }
    }

    /// A finger on the open deck: past its top, pulling down closes it as far as the finger
    /// goes, and going back up opens it again, then scrolls.
    private var listPull: some Gesture {
        DragGesture(minimumDistance: 4)
            .onChanged { value in
                let moved = value.translation.height
                if pullStart == nil {
                    if pull > 0 {
                        // It just went past the top: the stretch so far is about half the
                        // finger's way.
                        pullStart = moved - pull / 0.47
                    } else if isAtTop && moved > 0 {
                        // At its top already: on a phone, a finger that starts slowly keeps the
                        // scroll view from taking the touch, so it never stretches. The deck
                        // closes from here.
                        pullStart = moved
                    } else {
                        return
                    }
                }
                let past = moved - (pullStart ?? moved)
                guard past >= 0 else {
                    pullStart = nil
                    if heldProgress != nil {
                        heldProgress = nil
                        overshoot = 0
                        isDragging = false
                    }
                    return
                }
                beginHandChange()
                heldProgress = max(0, 1 - past / travel)
                overshoot = Self.resisted(max(0, past - travel), limit: 60)
            }
            .onEnded { value in
                isDragging = false
                guard let start = pullStart, heldProgress != nil else {
                    pullStart = nil
                    return
                }
                pullStart = nil
                let past = value.translation.height - start
                let projected = value.predictedEndTranslation.height - start
                let closes = past > travel * 0.3 || projected > travel * 0.55
                settle(open: !closes, speed: -value.velocity.height / travel)
                if closes { onCollapse(true) }
            }
    }

    private func beginHandChange() {
        guard !isDragging else { return }
        isDragging = true
        handChange += 1
    }

    /// Lets the deck go open or closed from where the finger left it, at the speed it had, in
    /// progress per second.
    private func settle(open: Bool, speed: CGFloat) {
        let target: CGFloat = open ? 1 : 0
        let distance = abs(target - progress)
        let towards = open ? speed : -speed
        let velocity = distance > 0.01 ? min(12, max(-12, towards / distance)) : 0
        let spring = open ? Theme.deckOpenByHand : Theme.deckCloseByHand
        handChange += 1
        let change = handChange
        withAnimation(.interpolatingSpring(spring, initialVelocity: velocity), completionCriteria: .removed) {
            heldProgress = target
        } completion: {
            guard change == handChange else { return }
            heldProgress = nil
        }
        withAnimation(.interpolatingSpring(Theme.deckOvershootReturn)) { overshoot = 0 }
    }

    /// `distance`, followed one to one at first and less and less on the way to `limit`.
    private static func resisted(_ distance: CGFloat, limit: CGFloat) -> CGFloat {
        limit * (1 - 1 / (distance / limit + 1))
    }
}

/// What the home screen reads of its scroll view.
private struct ScrollMetrics: Equatable {
    var visibleHeight: CGFloat
    /// How far the content is pulled down past its top.
    var pull: CGFloat
    /// Whether the content is at its top, or pulled past it.
    var isAtTop: Bool

    init(_ geometry: ScrollGeometry) {
        // The scroll view reaches under the bars, and its insets are what they cover.
        visibleHeight = max(0, geometry.visibleRect.height - geometry.contentInsets.top - geometry.contentInsets.bottom)
        let scrolled = geometry.contentOffset.y + geometry.contentInsets.top
        pull = max(0, -scrolled)
        isAtTop = scrolled <= 0.5
    }
}

/// "Good afternoon, Martin" over "What can I help with?", for the time of day it was when the
/// screen showed.
struct Greeting: View {
    @State private var hello = Greeting.hello(at: .now)

    var body: some View {
        VStack(spacing: 5) {
            Text("\(hello), \(Config.userName)")
                .foregroundStyle(Theme.primaryText)
            Text("What can I help with?")
                .foregroundStyle(Theme.secondaryText)
        }
        .font(.system(size: 20))
        .multilineTextAlignment(.center)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("home.greeting")
    }

    /// Morning until noon, afternoon until six, then evening.
    static func hello(at date: Date) -> String {
        switch Calendar.current.component(.hour, from: date) {
        case 4..<12: "Good morning"
        case 12..<18: "Good afternoon"
        default: "Good evening"
        }
    }
}
