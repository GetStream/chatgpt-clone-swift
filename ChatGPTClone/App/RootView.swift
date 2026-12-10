import StreamAgentsCore
import SwiftUI

/// The conversation on screen, and the sidebar over it.
///
/// Opening the sidebar blurs the conversation away under a pale veil, slightly shrinking it,
/// while the sidebar's rows slide in from the left and sharpen; closing it runs the same in
/// reverse. Picking a conversation, or New, gives it a fresh `ChatScreen`, which blurs in as the
/// sidebar leaves; New over a new conversation nothing was asked in yet only closes the sidebar,
/// so home is there at once, as in the reference.
struct RootView: View {
    @State private var conversations = Conversations()
    @State private var isSidebarOpen = false
    /// Which conversation a screen was made for. It changes only when the person picks one, so a
    /// new conversation getting its session keeps the screen it was started on.
    @State private var screen = Screen()
    /// The conversation shown: the one picked, or the session a new one became.
    @State private var currentID: String?
    /// Home, Dot or More, kept here so the sidebar can choose it too.
    @State private var tab: AppTab = .home

    private struct Screen {
        var sessionID: String?
        var isIncognito = false
        var draft: ChatDraft?
        var key = UUID()
    }

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()

            ChatScreen(
                sessionID: screen.sessionID,
                isIncognito: screen.isIncognito,
                draft: screen.draft,
                title: conversations.title(of: currentID),
                tab: $tab,
                onOpenSidebar: { setSidebarOpen(true) },
                onStarted: { id in
                    currentID = id
                    // The router titles a conversation shortly after its first answer.
                    Task {
                        try? await Task.sleep(for: .seconds(6))
                        await conversations.reload()
                    }
                },
                onNewChat: { incognito, draft in show(nil, incognito: incognito, draft: draft) }
            )
            .id(screen.key)
            .transition(.blurFade(radius: 16, scale: 0.98))
            .blur(radius: isSidebarOpen ? 28 : 0)
            .opacity(isSidebarOpen ? 0.75 : 1)
            .scaleEffect(isSidebarOpen ? 0.97 : 1)
            .allowsHitTesting(!isSidebarOpen)
            // A swipe in from the leading edge opens the sidebar, as in the reference. Alongside
            // the screen's own gestures, so taps near the edge still reach its buttons.
            .simultaneousGesture(
                DragGesture(minimumDistance: 20, coordinateSpace: .global)
                    .onEnded { value in
                        guard value.startLocation.x < 28,
                              value.translation.width > 60,
                              abs(value.translation.height) < 60 else { return }
                        setSidebarOpen(true)
                    }
            )

            if isSidebarOpen {
                Theme.background.opacity(0.4)
                    .ignoresSafeArea()
                    .transition(.opacity)
                    .accessibilityHidden(true)

                SidebarView(
                    conversations: conversations,
                    selectedID: currentID,
                    onSelectTab: select,
                    onNew: { show(nil, incognito: false) },
                    onOpen: { session in show(session.id, incognito: false) },
                    onClose: { setSidebarOpen(false) }
                )
                .transition(
                    .modifier(
                        active: SidebarEntrance(progress: 0),
                        identity: SidebarEntrance(progress: 1)
                    )
                )
            }
        }
        .onChange(of: isSidebarOpen) { _, open in
            // The router titles conversations as it goes, so the list is read each time it shows.
            if open { Task { await conversations.reload() } }
        }
        .task { await conversations.reload() }
    }

    private func setSidebarOpen(_ open: Bool) {
        if open {
            UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
        }
        withAnimation(open ? Theme.sidebarSpring : Theme.sidebarCloseSpring) { isSidebarOpen = open }
    }

    /// Shows a conversation from the list, or a new one, on a screen of its own.
    private func show(_ sessionID: String?, incognito: Bool, draft: ChatDraft? = nil) {
        let isNewOverUnused = sessionID == nil && !incognito && draft == nil && isUnused
        withAnimation(Theme.sidebarCloseSpring) {
            if !isNewOverUnused, sessionID != currentID || sessionID == nil {
                screen = Screen(sessionID: sessionID, isIncognito: incognito, draft: draft)
                currentID = sessionID
            }
            tab = .home
            isSidebarOpen = false
        }
    }

    /// Whether the screen is a new, ordinary conversation nothing was asked in yet.
    private var isUnused: Bool {
        screen.sessionID == nil && currentID == nil && !screen.isIncognito
    }

    /// Home, Dot or More from the sidebar. Home leaves a conversation for a new one; Dot and
    /// More show over the conversation on screen, Dot on its session.
    private func select(_ choice: AppTab) {
        if choice == .home, !isUnused {
            show(nil, incognito: false)
            return
        }
        withAnimation(Theme.sidebarCloseSpring) {
            tab = choice
            isSidebarOpen = false
        }
    }
}

/// The sidebar's way in and out: from 24 pt to the left, blurred and transparent.
private struct SidebarEntrance: ViewModifier, Animatable {
    var progress: Double

    var animatableData: Double {
        get { progress }
        set { progress = newValue }
    }

    func body(content: Content) -> some View {
        content
            .offset(x: (1 - progress) * -24)
            .blur(radius: (1 - min(progress, 1)) * 10)
            .opacity(min(1, progress * 1.4))
    }
}
