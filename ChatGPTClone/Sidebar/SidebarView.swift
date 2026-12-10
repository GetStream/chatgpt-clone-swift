import StreamAgentsCore
import SwiftUI

/// The sidebar of the reference: not a drawer, but a layer over the whole screen. The screen
/// behind blurs away under a pale veil, and the sidebar's rows slide in from the left and
/// sharpen. At the bottom, a blue "New", search and the person's avatar.
struct SidebarView: View {
    @Bindable var conversations: Conversations
    let selectedID: String?
    let onSelectTab: (AppTab) -> Void
    let onNew: () -> Void
    let onOpen: (Session) -> Void
    let onClose: () -> Void

    @State private var isSearching = false
    @FocusState private var isSearchFocused: Bool

    var body: some View {
        ZStack(alignment: .bottom) {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    if !isSearching {
                        navigation
                            .transition(.blurFade(radius: 6))
                    }
                    chats
                }
                .padding(.horizontal, 28)
                .padding(.top, 10)
                .padding(.bottom, 120)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .scrollIndicators(.hidden)
            .scrollDismissesKeyboard(.interactively)
            .mask {
                VStack(spacing: 0) {
                    Color.black
                    LinearGradient(colors: [.black, .clear], startPoint: .top, endPoint: .bottom)
                        .frame(height: 110)
                }
                .ignoresSafeArea()
            }

            bottomBar
                .padding(.horizontal, 20)
                .padding(.bottom, 6)
                // As in the reference, only the rows slide as the sidebar comes and goes: the bar
                // stays where it is and only sharpens or blurs. It undoes the slide frame by
                // frame; the app is portrait only, so the sidebar rests at the screen's edge.
                .visualEffect { content, proxy in
                    content.offset(x: -proxy.frame(in: .global).minX)
                }
        }
        .animation(Theme.chromeSpring, value: isSearching)
        .gesture(
            DragGesture(minimumDistance: 24)
                .onEnded { value in
                    if value.translation.width < -60, abs(value.translation.height) < 80 { onClose() }
                }
        )
        .task(id: conversations.searchText) {
            if !conversations.searchText.isEmpty {
                try? await Task.sleep(for: .milliseconds(300))
                guard !Task.isCancelled else { return }
            }
            await conversations.reload()
        }
    }

    // MARK: - Parts

    private var navigation: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(AppTab.allCases) { tab in
                Button {
                    onSelectTab(tab)
                } label: {
                    HStack(spacing: 14) {
                        Image(systemName: tab.icon.replacingOccurrences(of: ".fill", with: ""))
                            .font(.system(size: 20, weight: .regular))
                            .frame(width: 28)
                        Text(tab.title)
                            .font(.system(size: 23))
                    }
                    .foregroundStyle(Theme.primaryText)
                    .frame(maxWidth: .infinity, minHeight: 56, alignment: .leading)
                    .contentShape(.rect)
                }
                .buttonStyle(SidebarRowStyle())
                .accessibilityIdentifier("sidebar.\(tab.rawValue)")
            }
        }
        .padding(.bottom, 34)
    }

    private var chats: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(isSearching && !conversations.searchText.isEmpty ? "Results" : "Chats")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(Theme.primaryText)
                .padding(.bottom, 8)

            if conversations.failure != nil {
                // The SDK's error says what failed; the list says what it means here.
                HStack(spacing: 12) {
                    Text("Your chats couldn't load.")
                        .font(.system(size: 15))
                        .foregroundStyle(Theme.secondaryText)
                    Button("Try again") {
                        Task { await conversations.reload() }
                    }
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Theme.primaryText)
                }
                .padding(.vertical, 12)
            } else if conversations.hasLoaded && conversations.items.isEmpty {
                Text(conversations.searchText.isEmpty ? "Your chats will show up here." : "No chats match.")
                    .font(.system(size: 15))
                    .foregroundStyle(Theme.secondaryText)
                    .padding(.vertical, 12)
            }

            ForEach(conversations.items) { session in
                Button {
                    onOpen(session)
                } label: {
                    Text(session.title.isEmpty ? "New conversation" : session.title)
                        .font(.system(size: 16, weight: session.id == selectedID ? .semibold : .regular))
                        .foregroundStyle(Theme.primaryText)
                        .lineLimit(1)
                        .frame(maxWidth: .infinity, minHeight: 48, alignment: .leading)
                        .contentShape(.rect)
                }
                .buttonStyle(SidebarRowStyle())
                .contextMenu {
                    Button("Delete", systemImage: "trash", role: .destructive) {
                        Task { await conversations.delete(session) }
                    }
                }
                .transition(.blurFade(radius: 4))
            }
        }
        .animation(Theme.chromeSpring, value: conversations.items.map(\.id))
    }

    @ViewBuilder
    private var bottomBar: some View {
        GlassEffectContainer(spacing: 12) {
            HStack(spacing: 10) {
                if isSearching {
                    HStack(spacing: 8) {
                        Image(systemName: "magnifyingglass")
                            .foregroundStyle(Theme.secondaryText)
                        TextField("Search chats", text: $conversations.searchText)
                            .focused($isSearchFocused)
                            .submitLabel(.search)
                            .accessibilityIdentifier("sidebar.searchField")
                    }
                    .font(.system(size: 17))
                    .padding(.horizontal, 16)
                    .frame(height: 46)
                    .glassEffect(.regular.interactive(), in: .capsule)
                    .transition(.blurFade(radius: 6))

                    Button {
                        conversations.searchText = ""
                        isSearchFocused = false
                        isSearching = false
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 16, weight: .medium))
                            .foregroundStyle(Theme.primaryText)
                            .frame(width: 46, height: 46)
                    }
                    .buttonStyle(.plain)
                    .glassEffect(.regular.interactive(), in: .circle)
                    .accessibilityLabel("Close search")
                } else {
                    Button(action: onNew) {
                        Label("New", systemImage: "square.and.pencil")
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 20)
                            .frame(height: 50)
                    }
                    .buttonStyle(.plain)
                    .glassEffect(.regular.tint(Theme.newChatBlue).interactive(), in: .capsule)
                    .accessibilityIdentifier("sidebar.new")
                    .transition(.blurFade(radius: 6))

                    Spacer(minLength: 0)

                    Button {
                        isSearching = true
                        isSearchFocused = true
                    } label: {
                        Image(systemName: "magnifyingglass")
                            .font(.system(size: 18, weight: .medium))
                            .foregroundStyle(Theme.primaryText)
                            .frame(width: 50, height: 50)
                    }
                    .buttonStyle(.plain)
                    .glassEffect(.regular.interactive(), in: .circle)
                    .accessibilityLabel("Search chats")
                    .accessibilityIdentifier("sidebar.search")

                    Text(String(Config.userName.prefix(1)))
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 38, height: 38)
                        .background(Circle().fill(Theme.newChatBlue.gradient))
                        .padding(6)
                        .glassEffect(.regular, in: .circle)
                        .accessibilityLabel(Config.userName)
                }
            }
        }
    }
}

private struct SidebarRowStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .opacity(configuration.isPressed ? 0.5 : 1)
            .animation(Theme.chromeSpring, value: configuration.isPressed)
    }
}
