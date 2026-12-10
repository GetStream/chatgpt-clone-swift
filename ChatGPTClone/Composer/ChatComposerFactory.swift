import StreamAgentsUI
import SwiftUI

/// The SDK's `MessageComposer`, with its input replaced by the reference's composer.
///
/// `MessageComposer` keeps doing what it does: it asks through the session with the photos
/// attached and the reasoning effort of the chosen mode, stops the reply, follows whether the
/// agent is answering, owns the dictation, and presents the SDK's photo sheet. The pill, with
/// "+" and the microphone inside it, has no room beside the field, so the leading and trailing
/// slots are empty and everything is drawn by the input slot.
final class ChatComposerFactory: MessageComposerFactory {
    let model: ScreenModel

    init(model: ScreenModel) {
        self.model = model
    }

    func makeLeadingComposerView(options: MessageComposerLeadingViewOptions) -> some View {
        EmptyView()
    }

    func makeTrailingComposerView(options: MessageComposerTrailingViewOptions) -> some View {
        EmptyView()
    }

    func makeComposerInputView(options: MessageComposerInputViewOptions) -> some View {
        ComposerInputView(
            composerState: options.composerState,
            speechHandler: options.speechHandler,
            model: model,
            onMessageSend: options.onMessageSend,
            onStopGenerating: options.onStopGenerating
        )
    }
}

/// The two modes of the composer's model button: answer at once, or think first. The router
/// picks the model; a device may only ask for more reasoning (`ChatOption.reasoningEffort`).
enum ResponseMode {
    static let thinkingID = "thinking"

    static func thinking(selecting composer: MessageComposerState) -> ChatOption {
        ChatOption(
            id: thinkingID,
            title: "Thinking",
            description: "Thinks longer for better answers",
            icon: "lightbulb",
            shortTitle: "Thinking",
            reasoningEffort: "high"
        ) { [weak composer] in
            composer?.selectedChatOption = composer?.chatOptions.first { $0.id == thinkingID }
        }
    }

    /// A composer state with the Thinking option: on Instant, or carrying on `draft`.
    static func composerState(draft: ChatDraft? = nil) -> MessageComposerState {
        let state = MessageComposerState(
            attachments: draft?.attachments ?? [],
            temporaryAttachmentURLs: draft?.temporaryAttachments ?? [],
            isTextFieldFocused: draft?.isWriting ?? false
        )
        state.text = draft?.text ?? ""
        state.chatOptions = [thinking(selecting: state)]
        if draft?.isThinking == true {
            state.selectedChatOption = state.chatOptions.first
        }
        return state
    }
}

/// What the person was writing, carried to the new screen when a new conversation is switched
/// to or from a temporary one, so the switch keeps the words, the photos, the mode and the
/// keyboard.
struct ChatDraft {
    var text: String
    var attachments: [URL]
    var temporaryAttachments: Set<URL>
    var isThinking: Bool
    var isWriting: Bool

    init(of composer: MessageComposerState) {
        text = composer.text
        attachments = composer.attachments
        temporaryAttachments = composer.temporaryAttachmentURLs
        isThinking = composer.selectedChatOption?.id == ResponseMode.thinkingID
        isWriting = composer.isTextFieldFocused
    }
}
