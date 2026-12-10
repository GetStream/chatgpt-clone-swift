import StreamAgentsUI
import SwiftUI
import UniformTypeIdentifiers

/// One conversation, from its greeting to its replies: the top bar, the home screen or the
/// SDK's `MessageList`, and one SDK `MessageComposer` over the tab bar.
///
/// The screen owns the conversation's `AgentSessionState` and the composer's state, made once
/// for as long as it shows; `RootView` gives each conversation a screen of its own with `.id`.
/// A new conversation opens no session until the person starts writing, so opening the app or
/// tapping New leaves nothing in the list.
struct ChatScreen: View {
    /// The conversation to carry on, or nil for a new one.
    let sessionID: String?
    /// Whether a new conversation keeps nothing: no channel, no list, nothing remembered.
    let isIncognito: Bool
    /// The conversation's title from the list, if it has one yet.
    let title: String?
    let onOpenSidebar: () -> Void
    /// Says which session a new conversation became, once the person asked something in it.
    let onStarted: (String) -> Void
    /// Starts a new conversation, incognito or not, carrying on what was being written.
    let onNewChat: (_ incognito: Bool, _ draft: ChatDraft?) -> Void

    /// Home, Dot or More: chosen here from the tabs, or from the sidebar.
    @Binding var tab: AppTab

    @StateObject private var state: AgentSessionState
    @StateObject private var composer: MessageComposerState
    @State private var model: ScreenModel
    @State private var composerFactory: ChatComposerFactory
    @State private var conversationFactory: ConversationFactory
    /// The session once something was asked in it.
    @State private var usedSessionID: String?

    init(
        sessionID: String?,
        isIncognito: Bool,
        draft: ChatDraft?,
        title: String?,
        tab: Binding<AppTab>,
        onOpenSidebar: @escaping () -> Void,
        onStarted: @escaping (String) -> Void,
        onNewChat: @escaping (_ incognito: Bool, _ draft: ChatDraft?) -> Void
    ) {
        self.sessionID = sessionID
        self.isIncognito = isIncognito
        self.title = title
        _tab = tab
        self.onOpenSidebar = onOpenSidebar
        self.onStarted = onStarted
        self.onNewChat = onNewChat
        let model = ScreenModel()
        _model = State(initialValue: model)
        _composerFactory = State(initialValue: ChatComposerFactory(model: model))
        _state = StateObject(wrappedValue: Self.makeState(sessionID: sessionID, isIncognito: isIncognito))
        let composer = ResponseMode.composerState(draft: draft)
        _composer = StateObject(wrappedValue: composer)
        _conversationFactory = State(initialValue: ConversationFactory(composer: composer))
    }

    var body: some View {
        content
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Theme.background.ignoresSafeArea())
            .safeAreaBar(edge: .top, spacing: 0) { topBar }
            .safeAreaBar(edge: .bottom, spacing: 0) { bottomBar }
            .scrollEdgeEffectStyle(.soft, for: .all)
            .overlay { QuestionFlightLayer(model: model) }
            .overlay {
                PlusMenuLayer(model: model) { item in
                    model.setPlusMenuOpen(false)
                    choose(item)
                }
            }
            .fullScreenCover(isPresented: $model.isVoiceShown) {
                VoiceScreen(state: state) { model.isVoiceShown = false }
            }
            .fullScreenCover(isPresented: $model.isCameraShown) {
                CameraPicker { composer.appendAttachment($0) }
                    .ignoresSafeArea()
            }
            .fileImporter(isPresented: $model.isFileImporterShown, allowedContentTypes: [.image]) { result in
                if case .success(let url) = result, let copy = PickedFile.temporaryCopy(of: url) {
                    composer.appendAttachment(copy)
                }
            }
            .sheet(isPresented: $model.isPluginsShown) {
                PluginsSheet { prompt in
                    model.isPluginsShown = false
                    ask(prompt)
                }
                .presentationDetents([.medium])
                .presentationDragIndicator(.visible)
            }
            .task {
                // A conversation from the list shows its history at once.
                if sessionID != nil { state.open() }
            }
            .onReceive(composer.$text) { text in
                // Opening a session takes a moment, so a new conversation's opens as its first
                // question is written rather than once it is sent.
                guard sessionID == nil, state.session == nil, !text.isEmpty else { return }
                state.open()
            }
            .onChange(of: state.messages.contains { $0.role == .user }) { _, asked in
                guard asked, usedSessionID == nil, let id = state.session?.id else { return }
                usedSessionID = id
                if sessionID == nil, !isIncognito { onStarted(id) }
            }
            .onChange(of: state.session?.id) { _, id in
                guard let id, usedSessionID == nil, state.messages.contains(where: { $0.role == .user }) else { return }
                usedSessionID = id
                if sessionID == nil, !isIncognito { onStarted(id) }
            }
            .onChange(of: showsConversation, initial: true) { _, shows in model.isInConversation = shows }
            .onChange(of: composer.selectedChatOption?.id == ResponseMode.thinkingID, initial: true) { _, thinks in
                Theme.showsReasoningHeader(thinks)
            }
            .onDisappear(perform: close)
    }

    // MARK: - Middle

    /// Whether the conversation shows rather than the greeting: once anything is in it, or
    /// while a conversation from the list is read.
    private var showsConversation: Bool {
        state.hasMessages || isReading
    }

    private var isReading: Bool {
        sessionID != nil && !state.hasMessages && (state.connection == .idle || state.connection == .connecting)
    }

    private var isComposing: Bool {
        composer.isTextFieldFocused || !composer.text.isEmpty || !composer.attachments.isEmpty
    }

    @ViewBuilder
    private var content: some View {
        ZStack {
            switch tab {
            case .home:
                if showsConversation {
                    conversation
                        .transition(.blurFade(radius: 12, scale: 1.02))
                } else {
                    HomeView(
                        cards: HomeCard.all,
                        deck: model.deck,
                        isComposing: isComposing,
                        hasDraft: !composer.text.isEmpty,
                        onExpand: { byHand in model.setDeckExpanded(true, byHand: byHand) },
                        onCollapse: { byHand in model.setDeckExpanded(false, byHand: byHand) },
                        onAsk: { card in ask(card.prompt) }
                    )
                    .transition(.blurFade(radius: 12, scale: 0.97))
                }
            case .dot:
                DotView(state: state)
                    .transition(.blurFade(radius: 12))
            case .more:
                MoreView { prompt in ask(prompt) }
                    .transition(.blurFade(radius: 12))
            }

            if tab == .home && !showsConversation && composer.isTextFieldFocused && !model.isPlusMenuOpen {
                // As in the reference, a tap on the home screen while writing puts the keyboard
                // away; with nothing written, the composer folds back and the deck returns.
                Color.black.opacity(0.001)
                    .ignoresSafeArea()
                    .onTapGesture { composer.isTextFieldFocused = false }
                    .accessibilityHidden(true)
            }

            if model.isPlusMenuOpen {
                // Any tap outside the "+" menu closes it.
                Color.black.opacity(0.001)
                    .ignoresSafeArea()
                    .onTapGesture { model.setPlusMenuOpen(false) }
                    .accessibilityHidden(true)
            }
        }
        .animation(Theme.homeSpring, value: showsConversation)
        .animation(Theme.chromeSpring, value: tab)
    }

    @ViewBuilder
    private var conversation: some View {
        if isReading {
            ProgressView()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else if case .failed(let message, let cause, let isOffline) = state.connection, !state.hasMessages {
            SessionErrorState(
                failed: .init(message: message, cause: cause, isOffline: isOffline),
                onRetry: { state.retry() }
            )
        } else {
            MessageList(
                state: state,
                actions: [.rate, .regenerate],
                componentFactory: conversationFactory
            )
            // The reference's turns are 20 pt from the edges.
            .contentMargins(.horizontal, 4, for: .scrollContent)
            .environmentObject(state)
            .environment(model)
            .scrollDismissesKeyboard(.interactively)
            .accessibilityIdentifier("conversation.list")
        }
    }

    // MARK: - Bars

    private var topBarMode: TopBarMode {
        if tab == .home && !showsConversation {
            // As in the reference, the open deck keeps the menu and voice: a finger closes it.
            if isComposing { return .composing }
            return .home
        }
        if showsConversation && tab == .home {
            return .conversation(title: title ?? "")
        }
        return .home
    }

    private var topBar: some View {
        TopBar(
            mode: topBarMode,
            isIncognito: isIncognito,
            onLeading: {
                composer.isTextFieldFocused = false
                model.setPlusMenuOpen(false)
                onOpenSidebar()
            },
            onVoice: {
                composer.isTextFieldFocused = false
                model.isVoiceShown = true
            },
            onIncognito: { onNewChat(!isIncognito, ChatDraft(of: composer)) },
            onNewChat: { onNewChat(false, nil) }
        )
        .background { BarFade(edge: .top) }
    }

    private var bottomBar: some View {
        VStack(spacing: 0) {
            if state.isOffline {
                OfflineBanner(onRetry: { state.retry() })
                    .padding(.horizontal, Theme.composerInset)
                    .transition(.blurFade(radius: 6))
            }
            if let failure = sendFailure {
                failureBanner(failure)
                    .transition(.blurFade(radius: 6))
            }
            // No composer on the voice tab: a typed turn on a call is never finished.
            if tab != .dot {
                MessageComposer(state: state, composerState: composer, viewFactory: composerFactory)
                    .transition(.blurFade(radius: 8))
            }
            if showsTabBar {
                TabBar(tab: $tab)
                    // As in the reference, the tabs reach into the home indicator's area.
                    .padding(.bottom, -11)
                    .transition(.move(edge: .bottom).combined(with: .blurFade(radius: 6)))
            }
        }
        .background { BarFade(edge: .bottom) }
        .animation(Theme.composerSpring, value: showsTabBar)
        .animation(Theme.chromeSpring, value: tab)
        .animation(Theme.chromeSpring, value: sendFailure)
        .animation(Theme.chromeSpring, value: state.isOffline)
    }

    /// The tabs show under the composer at rest, in a conversation too, as in the reference;
    /// writing takes their place.
    private var showsTabBar: Bool {
        !isComposing
    }

    /// Why the session could not open, before anything is shown, or a question could not be
    /// asked. Errors on a reply show under it in the list, from the SDK's footer.
    private var sendFailure: String? {
        guard !showsConversation else { return nil }
        if case .failed(let message, _, _) = state.connection { return message }
        return nil
    }

    private func failureBanner(_ message: String) -> some View {
        HStack(spacing: 10) {
            Image(systemName: "exclamationmark.circle.fill")
                .foregroundStyle(.red)
            Text(message)
                .font(.system(size: 14))
                .lineLimit(2)
            Spacer(minLength: 0)
            Button("Retry") { state.retry() }
                .font(.system(size: 14, weight: .semibold))
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .glassEffect(.regular, in: .rect(cornerRadius: 18, style: .continuous))
        .padding(.horizontal, Theme.composerInset)
        .padding(.bottom, 4)
    }

    // MARK: - Actions

    /// Asks the agent from a card, a prompt tile or a plugin: the conversation takes the screen.
    private func ask(_ prompt: String) {
        tab = .home
        model.setDeckExpanded(false)
        state.createResponse(prompt, reasoningEffort: composer.selectedChatOption?.reasoningEffort)
    }

    private func choose(_ item: PlusMenuItem) {
        switch item {
        case .camera: model.isCameraShown = true
        // The SDK's own picker: recent photos, the camera, and the whole library.
        case .photos: composer.sheetShown = true
        case .files: model.isFileImporterShown = true
        case .plugins: model.isPluginsShown = true
        }
    }

    /// Closes the session as the screen goes. A new conversation's that was opened while its
    /// first question was written, and never asked, is deleted so it doesn't sit empty in the
    /// list. What it was is read at once, while the screen's state is still this screen's.
    private func close() {
        let state = state
        let session = state.session
        let asked = usedSessionID != nil || state.messages.contains { $0.role == .user }
        let isUnused = sessionID == nil && !isIncognito && !asked
        Task {
            await state.close()
            if let session, isUnused {
                try? await Assistant.sessions.delete(session.id)
            }
        }
    }

    private static func makeState(sessionID: String?, isIncognito: Bool) -> AgentSessionState {
        #if DEBUG
        if PreviewMode.isOn {
            return PreviewMode.state()
        }
        #endif
        return .connect(
            // A temporary chat ends for good when it is left; any other is detached, and
            // carries on when it is opened again from the list.
            closeOnDispose: isIncognito,
            startsImmediately: false,
            signIn: AIWebAuthentication.signIn(callbackURLScheme: Config.callbackScheme)
        ) {
            try await Assistant.openSession(id: sessionID, incognito: isIncognito)
        }
    }
}

/// The "+" menu, over the whole screen and placed from where the composer is. Drawn inside the
/// composer, in its bar, the rows above the composer would not take touches: a bar takes them
/// only within its own bounds.
private struct PlusMenuLayer: View {
    let model: ScreenModel
    let onSelect: (PlusMenuItem) -> Void

    var body: some View {
        GeometryReader { proxy in
            let origin = proxy.frame(in: .global).origin
            let composer = model.composerFrame
            // 8 pt left of and 6 pt below the composer's bottom-leading corner.
            PlusMenu(isOpen: model.isPlusMenuOpen, onSelect: onSelect)
                .offset(
                    x: composer.minX - 8 - origin.x,
                    y: composer.maxY + 6 - PlusMenu.size.height - origin.y
                )
        }
        .ignoresSafeArea()
    }
}
