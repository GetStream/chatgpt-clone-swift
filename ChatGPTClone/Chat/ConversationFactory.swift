import AVFoundation
import StreamAgentsUI
import SwiftUI

/// The slots of the SDK's `MessageList` this app changes; everything else (the person's
/// bubbles, the streaming Markdown, reasoning, tool steps, approval and sign-in cards, the
/// footer with errors and retry) is the SDK's own, themed through `AIAppearance`.
///
/// Its views read the conversation's `AgentSessionState` and the screen's `ScreenModel` from
/// the environment.
final class ConversationFactory: AgentSessionComponentFactory {
    /// The composer, whose mode says whether replies show their reasoning.
    private weak var composer: MessageComposerState?

    init(composer: MessageComposerState) {
        self.composer = composer
    }

    /// The SDK's reply, without its reasoning on Instant, which ChatGPT shows only when it
    /// thinks: a reply that has nothing else to show yet is the reference's dot.
    @ViewBuilder
    func makeAssistantMessage(options: AssistantMessageOptions) -> some View {
        let showsReasoning = composer?.selectedChatOption?.id == ResponseMode.thinkingID
        let parts = showsReasoning ? options.parts : options.parts.filter {
            if case .reasoning = $0 { false } else { true }
        }
        PacedReply(
            isLatest: options.state?.messages.last?.id == options.message.id,
            isEmpty: options.isGenerating && options.text.isEmpty && parts.isEmpty && options.attachments.isEmpty
        ) {
            AssistantMessageItem(
                options: AssistantMessageOptions(
                    message: options.message,
                    text: options.text,
                    isGenerating: options.isGenerating,
                    parts: parts,
                    attachments: options.attachments,
                    state: options.state,
                    onDecideTool: options.onDecideTool,
                    onConnectTool: options.onConnectTool,
                    onDeclineAuthorization: options.onDeclineAuthorization,
                    onRetryAuthorization: options.onRetryAuthorization
                ),
                factory: self
            )
        }
    }

    /// The person's question, as the SDK shows it, with ChatGPT's room under it before the reply.
    func makeUserMessage(options: UserMessageOptions) -> some View {
        UserQuestion(
            options: options,
            factory: self,
            showsReasoning: composer?.selectedChatOption?.id == ResponseMode.thinkingID
        )
    }


    /// Copy, read aloud, share and "⋯" under each finished reply, as ChatGPT has.
    func makeReplyActions(options: ReplyActionsOptions) -> some View {
        PacedActions(isLatest: options.isLatestReply) {
            ReplyActionsRow(text: options.text, actions: options.actions ?? AIReplyActions())
                // Where the reference's icons are, measured on screen.
                .padding(.leading, -6.2)
                .padding(.top, 1.5)
        }
    }

    /// The list only shows once there is a message; the home screen greets a new conversation.
    func makeEmptyView(options: EmptyViewOptions) -> some View {
        EmptyView()
    }
}

/// The person's question, as the SDK shows it, with room under it before the reply, as in the
/// reference. While the question glides here from the composer, this bubble is hidden and says
/// where it is, so the words land on it.
private struct UserQuestion<Factory: AgentSessionComponentFactory>: View {
    let options: UserMessageOptions
    let factory: Factory
    /// Whether replies show their thinking: the list's own "Thinking…" header then stands for
    /// the dot.
    let showsReasoning: Bool

    @EnvironmentObject private var state: AgentSessionState
    @Environment(ScreenModel.self) private var model
    @State private var frame: CGRect?

    /// Whether this is the question on its way: the one just sent, by its words.
    private var isInFlight: Bool {
        guard let flight = model.flight, flight.text == options.text else { return false }
        guard let message = options.message, !message.isPending else { return true }
        return message.id == state.messages.last { $0.role == .user }?.id
    }

    /// Whether this is the latest question, whose reply is to come.
    private var isLatest: Bool {
        guard let message = options.message, !message.isPending else { return true }
        return message.id == state.messages.last { $0.role == .user }?.id
    }

    /// ChatGPT's dot for the reply to come, on Instant: from a second after the question goes
    /// until the reply shows, as `ScreenModel.paceReply()` paces it. It goes before the reply
    /// comes in, or, when the reply is late, as soon as it is there.
    ///
    /// The list draws its own "Thinking…" header meanwhile, which has no slot to replace it:
    /// on Instant, `Theme.showsReasoningHeader` draws it clear.
    private var showsDot: Bool {
        guard isLatest, !showsReasoning, model.flight == nil, let last = state.messages.last else { return false }
        let isReady = last.role == .assistant && last.hasContent
        switch model.replyPace {
        case .early: return false
        case .dot: return true
        case .leaving: return !isReady
        case .shown: return !isReady && state.status.isBusy
        }
    }

    /// Where the reference's dot is: its top 36 pt under the bubble, at the reply's edge. The
    /// question's view reaches 19.7 pt under the bubble, and the dot is 17 pt tall.
    private static var dotOffset: CGFloat { 36 - 19.7 + 17 }

    var body: some View {
        UserMessageItem(factory: factory, text: options.text, attachments: options.attachments)
            .opacity(isInFlight ? 0 : 1)
            .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { frame = $0 }
            .onChange(of: isInFlight ? frame : nil, initial: true) { _, landing in
                // The list can show it out of sight for a moment as it scrolls to its end: the
                // words only go where it can be seen. Moved on by the list as they fly, they
                // follow it.
                guard let landing, landing.minY > 0, model.flight?.to != landing else { return }
                model.flight?.to = landing
            }
            // The reference's question sits this much further from its reply than the SDK's.
            .padding(.bottom, 19.7)
            // Drawn from here, under the question, which stays put while the list below it
            // changes from its thinking header to the reply.
            .overlay(alignment: .bottomLeading) {
                ZStack {
                    if showsDot {
                        WaitingDot()
                            // It grows in on its own, and shrinks away quickly, as the reference's.
                            .transition(.asymmetric(
                                insertion: .identity,
                                removal: .scale(scale: 0.01).combined(with: .opacity)
                            ))
                    }
                }
                .offset(y: Self.dotOffset)
                .animation(.easeIn(duration: 0.12), value: showsDot)
            }
    }
}

/// A reply, held to the reference's pace when it is the latest: until then its row keeps the
/// place of the list's thinking header, under the question's dot, and then the reply is
/// written in.
private struct PacedReply<Reply: View>: View {
    static var fade: Animation { .easeOut(duration: 0.22) }

    let isLatest: Bool
    /// Whether the reply has nothing to show yet.
    let isEmpty: Bool
    @ViewBuilder let reply: Reply

    @Environment(ScreenModel.self) private var model

    var body: some View {
        let shows = !isEmpty && (!isLatest || model.replyPace == .shown)
        ZStack(alignment: .topLeading) {
            if shows {
                // Written in from its leading edge, as the reference's words come.
                reply.transition(
                    .modifier(active: SweepReveal(progress: 0), identity: SweepReveal(progress: 1))
                        .animation(.easeOut(duration: 0.45))
                )
            } else if isLatest {
                Color.clear.frame(height: WaitingDot.rowHeight)
            } else {
                WaitingDot()
                    .frame(height: WaitingDot.rowHeight, alignment: .leading)
            }
        }
        .animation(Self.fade, value: shows)
    }
}

/// Shows a view from its leading edge to its trailing one, with a soft edge.
private struct SweepReveal: ViewModifier, Animatable {
    var progress: Double

    var animatableData: Double {
        get { progress }
        set { progress = newValue }
    }

    /// How wide the soft edge is.
    private static let feather: CGFloat = 56

    func body(content: Content) -> some View {
        content.mask {
            GeometryReader { proxy in
                // The view's width of black and then the soft edge, slid in from the leading side.
                let travel = proxy.size.width + Self.feather
                HStack(spacing: 0) {
                    Color.black.frame(width: proxy.size.width)
                    LinearGradient(colors: [.black, .clear], startPoint: .leading, endPoint: .trailing)
                        .frame(width: Self.feather)
                }
                .offset(x: travel * (progress - 1))
            }
        }
    }
}

/// The icons under the latest reply, which come once its words are in.
private struct PacedActions<Actions: View>: View {
    let isLatest: Bool
    @ViewBuilder let actions: Actions

    @Environment(ScreenModel.self) private var model

    var body: some View {
        let shows = !isLatest || model.replyPace == .shown
        actions
            .opacity(shows ? 1 : 0)
            // As the reference's, about a second after its words start.
            .animation(PacedReply<EmptyView>.fade.delay(0.95), value: shows)
    }
}

private extension AIMessage {
    /// Whether the reply has something for the person on Instant, which keeps its thinking and
    /// its tools' work to itself: words, attachments, or a tool that asks them something. Its
    /// text parts are its `text`, which a reply starts with empty.
    var hasContent: Bool {
        !text.isEmpty || !attachments.isEmpty || parts.contains { part in
            switch part {
            case .tool(let call): call.status.requiresUserAction
            case .ui, .source: true
            case .text, .reasoning: false
            }
        }
    }
}

/// ChatGPT's sign that a reply is coming: a 17 pt dot that grows in, then breathes, as in the
/// reference.
private struct WaitingDot: View {
    /// The height of the row it stands in for: the list's thinking header.
    static let rowHeight: CGFloat = 19

    @State private var isShown = false

    var body: some View {
        Circle()
            .fill(Theme.primaryText)
            .frame(width: 17, height: 17)
            .phaseAnimator([1, 0.88]) { dot, scale in
                dot.scaleEffect(scale)
            } animation: { _ in
                .easeInOut(duration: 0.6)
            }
            .scaleEffect(isShown ? 1 : 0.3)
            .opacity(isShown ? 1 : 0)
            .onAppear {
                withAnimation(.easeOut(duration: 0.2)) { isShown = true }
            }
            .accessibilityLabel("Answering")
    }
}

/// The reference's row under a reply: copy, read aloud and share, and "⋯" with asking again and
/// rating it.
private struct ReplyActionsRow: View {
    let text: String
    let actions: AIReplyActions

    @State private var copied = false
    @State private var reader = ReplyReader()

    var body: some View {
        HStack(spacing: 0) {
            button(copied ? "checkmark" : "square.on.square", label: "Copy") {
                UIPasteboard.general.string = text
                copied = true
                Task {
                    try? await Task.sleep(for: .seconds(1.5))
                    copied = false
                }
            }
            button(reader.isReading ? "stop.circle" : "speaker.wave.2", label: reader.isReading ? "Stop reading" : "Read aloud") {
                reader.toggle(text)
            }
            ShareLink(item: text) { icon("square.and.arrow.up") }
                .accessibilityLabel("Share")
            Menu {
                if let regenerate = actions.onRegenerate {
                    Button("Try again", systemImage: "arrow.clockwise", action: regenerate)
                }
                if let rate = actions.onRate {
                    Button(actions.rating == .positive ? "Remove rating" : "Good response", systemImage: "hand.thumbsup") {
                        rate(actions.rating == .positive ? nil : .positive)
                    }
                    Button(actions.rating == .negative ? "Remove rating" : "Bad response", systemImage: "hand.thumbsdown") {
                        rate(actions.rating == .negative ? nil : .negative)
                    }
                }
            } label: {
                icon("ellipsis")
            }
            .accessibilityLabel("More")
        }
        .contentTransition(.symbolEffect(.replace))
        .animation(Theme.chromeSpring, value: copied)
        .animation(Theme.chromeSpring, value: reader.isReading)
    }

    private func button(_ systemName: String, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) { icon(systemName) }
            .buttonStyle(.plain)
            .accessibilityLabel(label)
    }

    private func icon(_ systemName: String) -> some View {
        Image(systemName: systemName)
            .font(.system(size: 15))
            // As dark as the reference's.
            .foregroundStyle(Theme.primaryText.opacity(0.7))
            .frame(width: 30, height: 30)
            .contentShape(.rect)
    }
}

/// Reads a reply aloud with the system voice, and stops it.
@Observable
private final class ReplyReader: NSObject, AVSpeechSynthesizerDelegate {
    private(set) var isReading = false
    @ObservationIgnored private let synthesizer = AVSpeechSynthesizer()

    override init() {
        super.init()
        synthesizer.delegate = self
    }

    func toggle(_ text: String) {
        if synthesizer.isSpeaking {
            synthesizer.stopSpeaking(at: .immediate)
            return
        }
        synthesizer.speak(AVSpeechUtterance(string: text))
        isReading = true
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        Task { @MainActor in self.isReading = false }
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
        Task { @MainActor in self.isReading = false }
    }
}
