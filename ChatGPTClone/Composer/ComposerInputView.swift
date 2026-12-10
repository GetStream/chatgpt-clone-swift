import StreamAgentsUI
import SwiftUI

/// The composer of the reference: a glass pill with "+", a centred "Ask anything" ("Send a
/// message" in a conversation) and the microphone, which turns into a two-row card while the
/// person writes, with the field on top and "+", the mode and the microphone below.
///
/// One `ComposerLayout` places the same views in both forms, so the text field keeps its focus
/// and every button glides to its new place on the composer's spring as the card grows out of
/// the pill. It replaces the SDK's `MessageComposerInputView`, so it does what that did: the
/// picked photos above the field, dictation into the field, send once there is something to
/// send, stop while the agent answers, and keeping `isTextFieldFocused` and the field's focus
/// in step.
struct ComposerInputView: View {
    @ObservedObject var composerState: MessageComposerState
    let speechHandler: SpeechHandler
    let model: ScreenModel
    let onMessageSend: (MessageData) -> Void
    let onStopGenerating: (() -> Void)?

    @FocusState private var isFocused: Bool
    /// Whether the field's placeholder is held back: as in the reference, the card that rides
    /// down on the keyboard after a send is empty, and the words come back with the pill.
    @State private var holdsPlaceholder = false

    /// The card while the person writes, or has something written or attached.
    ///
    /// Read from the composer's state rather than the field's own focus, so the card grows in
    /// the same update that hides the tabs and the suggestions above it, as the keyboard rises.
    private var isExpanded: Bool {
        composerState.isTextFieldFocused || !composerState.text.isEmpty || !composerState.attachments.isEmpty
    }

    private var canSend: Bool {
        !composerState.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            || !composerState.attachments.isEmpty
    }

    private var showsAction: Bool { canSend || composerState.isGenerating }

    private var placeholder: String { model.isInConversation ? "Send a message" : "Ask anything" }
    private static let inputFont = Font.system(size: 17)

    var body: some View {
        ComposerLayout(isExpanded: isExpanded, showsAction: showsAction) {
            ComposerAttachmentsRow(composerState: composerState)
            plusButton
            textField
            ResponseModeButton(composerState: composerState)
                .opacity(isExpanded ? 1 : 0)
                .blur(radius: isExpanded ? 0 : 4)
                // Hidden in the pill: neither tapped there nor read out.
                .allowsHitTesting(isExpanded)
                .accessibilityHidden(!isExpanded)
            SpeechToTextButton(speechHandler: speechHandler) { transcript in
                composerState.text = transcript
            }
            .frame(width: 44, height: 44)
            .accessibilityIdentifier("composer.dictate")
            actionButton
            // Measures the placeholder, so the resting field is exactly as wide as its words.
            Text(placeholder)
                .font(Self.inputFont)
                .fixedSize()
                .hidden()
                .accessibilityHidden(true)
        }
        .background {
            // Tapping anywhere on the pill writes, not only on its words.
            Color.clear
                .contentShape(.rect)
                .onTapGesture { isFocused = true }
        }
        .glassEffect(
            .regular.interactive(),
            in: .rect(cornerRadius: isExpanded ? Theme.composerFocusedRadius : Theme.composerHeight / 2, style: .continuous)
        )
        // The "+" menu is drawn over the whole screen by `ChatScreen`, out of this frame.
        .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { frame in
            model.composerFrame = frame
        }
        // 16 pt come from `MessageComposer`: 20 pt from the edges at rest, 12 pt as a card.
        .padding(.horizontal, isExpanded ? Theme.composerFocusedInset - 16 : Theme.composerInset - 16)
        // As a card, it stands a little further off the keyboard, as in the reference.
        .padding(.bottom, isExpanded ? 4.2 : 0)
        .animation(Theme.composerSpring, value: isExpanded)
        .animation(Theme.chromeSpring, value: showsAction)
        .animation(Theme.chromeSpring, value: composerState.isGenerating)
        .animation(Theme.chromeSpring, value: composerState.attachments)
        .onAppear {
            if composerState.isTextFieldFocused { isFocused = true }
        }
        .onChange(of: composerState.isTextFieldFocused) { _, focused in
            if isFocused != focused { isFocused = focused }
        }
        .onChange(of: isFocused) { _, focused in
            if composerState.isTextFieldFocused != focused { composerState.isTextFieldFocused = focused }
            if focused { model.setPlusMenuOpen(false) }
        }
    }

    // MARK: - Parts

    private var plusButton: some View {
        Button {
            model.setPlusMenuOpen(!model.isPlusMenuOpen)
        } label: {
            Image(systemName: "plus")
                .font(.system(size: 22.3, weight: .regular))
                .foregroundStyle(Theme.primaryText)
                .frame(width: 44, height: 44)
                .contentShape(.circle)
        }
        .buttonStyle(.plain)
        // The menu grows out of the "+", so it goes at once, and comes back once the menu
        // has folded almost to a circle on it, as in the reference.
        .opacity(model.isPlusMenuOpen ? 0 : 1)
        .animation(
            model.isPlusMenuOpen ? .easeOut(duration: 0.06) : .easeInOut(duration: 0.1).delay(0.16),
            value: model.isPlusMenuOpen
        )
        .accessibilityLabel("Add photos and files")
        .accessibilityIdentifier("composer.plus")
    }

    private var textField: some View {
        TextField(
            "",
            text: $composerState.text,
            prompt: Text(holdsPlaceholder ? "" : placeholder).foregroundStyle(Theme.secondaryText),
            axis: .vertical
        )
        .lineLimit(1...6)
        .font(Self.inputFont)
        // Leading even at rest, where the field is only as wide as "Ask anything" and centred,
        // so the cursor sits just before the words, as in the reference, and the words glide
        // to the card's edge as it opens. A centred multi-line field draws its cursor apart
        // from its placeholder.
        .multilineTextAlignment(.leading)
        .textFieldStyle(.plain)
        // As in the reference, the bar over the keyboard offers words, not Writing Tools.
        .writingToolsBehavior(.disabled)
        // The reference's cursor is its blue, as send is.
        .tint(Theme.accent)
        .focused($isFocused)
        .submitLabel(.return)
        .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { frame in
            model.fieldFrame = frame
        }
        .accessibilityIdentifier("composer.input")
    }

    @ViewBuilder
    private var actionButton: some View {
        ZStack {
            if composerState.isGenerating {
                Button {
                    onStopGenerating?()
                } label: {
                    Image(systemName: "stop.fill")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 32, height: 32)
                        .background(Circle().fill(Self.actionFill))
                }
                .accessibilityLabel("Stop")
                .accessibilityIdentifier("composer.stop")
                .transition(.blurFade(radius: 4, scale: 0.5))
            } else if canSend {
                Button(action: send) {
                    Image(systemName: "arrow.up")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 32, height: 32)
                        .background(Circle().fill(Self.actionFill))
                }
                .accessibilityLabel("Send")
                .accessibilityIdentifier("composer.send")
                .transition(.blurFade(radius: 4, scale: 0.5))
            }
        }
        .buttonStyle(.plain)
        .frame(width: 44, height: 44)
    }

    /// Send and stop are the reference's solid blue: a hierarchical style such as `.primary`
    /// turns vibrant, and grey, on glass.
    private static let actionFill = Theme.accent

    private func send() {
        guard canSend else { return }
        // Stopped first, so what it still hears doesn't come back into the empty composer.
        speechHandler.stop()
        // As in the reference, a one-line question glides from here to its bubble; a longer one,
        // or one with photos, shows there as the list shows it.
        let question = composerState.text.trimmingCharacters(in: .whitespacesAndNewlines)
        if composerState.attachments.isEmpty, !question.contains("\n"), model.fieldFrame.height < 30 {
            model.flight = QuestionFlight(text: question, from: model.fieldFrame)
        }
        model.paceReply()
        onMessageSend(MessageData(
            text: composerState.text,
            attachments: composerState.attachments,
            chatOption: composerState.selectedChatOption
        ))
        composerState.clearAfterSending()
        // As in the reference, the keyboard goes as the question goes up, the composer riding
        // down on it. Not until the conversation is on screen: building it holds up the next
        // frame, and the composer's move, which runs on through that time, would be over before
        // the keyboard's had begun.
        holdsPlaceholder = true
        Task {
            isFocused = false
            try? await Task.sleep(for: .seconds(0.2))
            holdsPlaceholder = false
        }
    }
}

/// Places the composer's views as a pill or as a card. Subviews, in order: the photos row,
/// "+", the field, the mode button, the microphone, send or stop, and the hidden placeholder
/// that measures how wide the resting field is.
///
/// At rest: one 46 pt row, "+" and the microphone 23 pt in from the ends, the field between
/// them. As a card: the photos and the field on top, 16 pt in, and a 44 pt row of buttons
/// below. Measured on the reference.
struct ComposerLayout: Layout {
    var isExpanded: Bool
    var showsAction: Bool

    private let restingHeight = Theme.composerHeight
    private let button: CGFloat = 44
    private let edge: CGFloat = 1
    private let fieldInset: CGFloat = 16
    private let top: CGFloat = 16.8
    private let rowGap: CGFloat = 7.1
    private let bottom: CGFloat = 1.1

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.replacingUnspecifiedDimensions().width
        guard subviews.count == 7 else { return .zero }
        if !isExpanded {
            let field = subviews[2].sizeThatFits(.init(width: restingFieldWidth(width, subviews: subviews), height: nil))
            return CGSize(width: width, height: max(restingHeight, field.height + 20))
        }
        return CGSize(width: width, height: expandedLayout(width: width, subviews: subviews).height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        guard subviews.count == 7 else { return }
        subviews[6].place(at: bounds.origin, proposal: .unspecified)
        let width = bounds.width
        let trailingActionX = bounds.maxX - edge - button / 2
        // Beside send in the card, further off than beside stop in the pill.
        let micX = showsAction ? trailingActionX - (isExpanded ? 46 : 40) : trailingActionX
        let buttonProposal = ProposedViewSize(width: button, height: button)

        if !isExpanded {
            let midY = bounds.midY
            subviews[0].place(at: CGPoint(x: bounds.minX + fieldInset, y: bounds.minY + 4), anchor: .topLeading, proposal: .zero)
            subviews[1].place(at: CGPoint(x: bounds.minX + edge + button / 2, y: midY), anchor: .center, proposal: buttonProposal)
            let fieldWidth = restingFieldWidth(width, subviews: subviews)
            // Centred; while a reply streams, with stop beside the microphone, after the "+".
            if showsAction {
                subviews[2].place(at: CGPoint(x: bounds.minX + edge + button + 2, y: midY), anchor: .leading, proposal: .init(width: fieldWidth, height: nil))
            } else {
                // The words centred: the room for the cursor is after them.
                subviews[2].place(at: CGPoint(x: bounds.midX + Self.cursorRoom / 2, y: midY), anchor: .center, proposal: .init(width: fieldWidth, height: nil))
            }
            let mode = subviews[3].sizeThatFits(.unspecified)
            subviews[3].place(at: CGPoint(x: bounds.minX + edge + button, y: midY), anchor: .leading, proposal: .init(mode))
            subviews[4].place(at: CGPoint(x: micX, y: midY), anchor: .center, proposal: buttonProposal)
            subviews[5].place(at: CGPoint(x: trailingActionX, y: midY), anchor: .center, proposal: buttonProposal)
            return
        }

        let layout = expandedLayout(width: width, subviews: subviews)
        subviews[0].place(at: CGPoint(x: bounds.minX + fieldInset - 4, y: bounds.minY + top), anchor: .topLeading,
                          proposal: .init(width: width - 2 * (fieldInset - 4), height: layout.attachments))
        subviews[2].place(at: CGPoint(x: bounds.minX + fieldInset, y: bounds.minY + layout.fieldY), anchor: .topLeading,
                          proposal: .init(width: width - 2 * fieldInset, height: layout.field))
        let rowY = bounds.minY + layout.rowY + button / 2
        subviews[1].place(at: CGPoint(x: bounds.minX + edge + button / 2, y: rowY), anchor: .center, proposal: buttonProposal)
        let mode = subviews[3].sizeThatFits(.unspecified)
        subviews[3].place(at: CGPoint(x: bounds.minX + edge + button + 4, y: rowY), anchor: .leading, proposal: .init(mode))
        subviews[4].place(at: CGPoint(x: micX, y: rowY), anchor: .center, proposal: buttonProposal)
        subviews[5].place(at: CGPoint(x: trailingActionX, y: rowY), anchor: .center, proposal: buttonProposal)
    }

    /// The resting field: the placeholder's width, with room for the cursor, at most the room
    /// between the buttons.
    private func restingFieldWidth(_ width: CGFloat, subviews: Subviews) -> CGFloat {
        let room = max(0, width - 2 * (edge + button) - (showsAction ? 40 : 0))
        let words = subviews[6].sizeThatFits(.unspecified).width + Self.cursorRoom
        return min(room, words)
    }

    private static let cursorRoom: CGFloat = 8

    private struct Expanded {
        var attachments: CGFloat
        var fieldY: CGFloat
        var field: CGFloat
        var rowY: CGFloat
        var height: CGFloat
    }

    private func expandedLayout(width: CGFloat, subviews: Subviews) -> Expanded {
        let attachments = subviews[0].sizeThatFits(.init(width: width - 2 * (fieldInset - 4), height: nil)).height
        let fieldY = top + (attachments > 0 ? attachments + 10 : 0)
        let field = subviews[2].sizeThatFits(.init(width: width - 2 * fieldInset, height: nil)).height
        let rowY = fieldY + field + rowGap
        return Expanded(attachments: attachments, fieldY: fieldY, field: field, rowY: rowY, height: rowY + button + bottom)
    }
}

/// "Juno" and the mode: Instant, or Thinking, which asks with more reasoning. A system menu,
/// which morphs out of its label on iOS 26.
private struct ResponseModeButton: View {
    @ObservedObject var composerState: MessageComposerState

    private var isThinking: Bool { composerState.selectedChatOption?.id == ResponseMode.thinkingID }

    var body: some View {
        Menu {
            Button {
                composerState.selectedChatOption = nil
            } label: {
                Label("Instant", systemImage: isThinking ? "bolt" : "checkmark")
                Text("Answers right away")
            }
            Button {
                composerState.chatOptions.first { $0.id == ResponseMode.thinkingID }?.action()
            } label: {
                Label("Thinking", systemImage: isThinking ? "checkmark" : "lightbulb")
                Text("Thinks longer for better answers")
            }
        } label: {
            HStack(spacing: 4) {
                Text("6.2")
                    .fontWeight(.medium)
                    .foregroundStyle(Theme.primaryText)
                Text(isThinking ? "Thinking" : "Instant")
                    .foregroundStyle(Theme.secondaryText)
                    .contentTransition(.interpolate)
            }
            .font(.system(size: 15))
            .padding(.horizontal, 6)
            .frame(height: 36)
            .contentShape(.rect)
        }
        .animation(Theme.chromeSpring, value: isThinking)
        .accessibilityIdentifier("composer.mode")
    }
}

/// The photos picked for the next question, above the field, each with a button that takes it
/// out again.
private struct ComposerAttachmentsRow: View {
    @ObservedObject var composerState: MessageComposerState

    var body: some View {
        if composerState.attachments.isEmpty {
            Color.clear.frame(width: 0, height: 0)
        } else {
            ScrollView(.horizontal) {
                HStack(spacing: 8) {
                    ForEach(composerState.attachments, id: \.self) { url in
                        AttachmentThumbnail(url: url) {
                            composerState.removeAttachment(url)
                        }
                        .transition(.blurFade(radius: 6, scale: 0.7))
                    }
                }
                .padding(.top, 2)
            }
            .scrollIndicators(.hidden)
            .frame(height: 62)
        }
    }
}

private struct AttachmentThumbnail: View {
    let url: URL
    let onRemove: () -> Void

    @State private var image: UIImage?

    var body: some View {
        ZStack(alignment: .topTrailing) {
            Group {
                if let image {
                    Image(uiImage: image).resizable().scaledToFill()
                } else {
                    Theme.pill
                }
            }
            .frame(width: 58, height: 58)
            .clipShape(.rect(cornerRadius: 14, style: .continuous))

            Button(action: onRemove) {
                Image(systemName: "xmark")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 20, height: 20)
                    .background(Circle().fill(.black.opacity(0.7)))
            }
            .buttonStyle(.plain)
            .offset(x: 4, y: -2)
            .accessibilityLabel("Remove photo")
        }
        .task(id: url) {
            // UIKit's async thumbnailing decodes off the main thread.
            image = await UIImage(contentsOfFile: url.path)?.byPreparingThumbnail(ofSize: CGSize(width: 174, height: 174))
        }
    }
}
