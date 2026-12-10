import SwiftUI

/// The More tab: things to start with, each asking the agent in a new conversation turn.
struct MoreView: View {
    let onAsk: (String) -> Void

    private struct Tile: Identifiable {
        let id: String
        let icon: String
        let tint: Color
        let title: String
        let prompt: String
    }

    private let tiles: [Tile] = [
        Tile(id: "plan", icon: "map", tint: .green, title: "Plan a trip", prompt: "Plan a relaxed weekend in Ohrid for two."),
        Tile(id: "write", icon: "pencil.line", tint: .orange, title: "Help me write", prompt: "Help me write a friendly note declining a meeting."),
        Tile(id: "learn", icon: "graduationcap", tint: .blue, title: "Explain it simply", prompt: "Explain how vaccines train the immune system, simply."),
        Tile(id: "cook", icon: "fork.knife", tint: .pink, title: "What to cook", prompt: "What can I cook tonight in 20 minutes with pantry staples?"),
        Tile(id: "remind", icon: "calendar", tint: .purple, title: "My day", prompt: "What's on my calendar today?"),
        Tile(id: "decide", icon: "scalemass", tint: .teal, title: "Help me decide", prompt: "Help me weigh renting versus buying, with the questions I should ask myself."),
    ]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Text("More")
                    .font(.system(size: 28, weight: .semibold))
                    .padding(.horizontal, 4)
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 14), GridItem(.flexible(), spacing: 14)], spacing: 14) {
                    ForEach(tiles) { tile in
                        Button {
                            onAsk(tile.prompt)
                        } label: {
                            VStack(alignment: .leading, spacing: 18) {
                                Image(systemName: tile.icon)
                                    .font(.system(size: 20, weight: .medium))
                                    .foregroundStyle(tile.tint)
                                    .frame(width: 42, height: 42)
                                    .background(Circle().fill(tile.tint.opacity(0.12)))
                                Text(tile.title)
                                    .font(.system(size: 16, weight: .semibold))
                                    .foregroundStyle(Theme.primaryText)
                            }
                            .frame(maxWidth: .infinity, minHeight: 120, alignment: .topLeading)
                            .padding(16)
                            .background(
                                RoundedRectangle(cornerRadius: Theme.cardRadius, style: .continuous)
                                    .fill(Theme.card)
                                    .shadow(color: .black.opacity(0.06), radius: 12, y: 4)
                            )
                        }
                        .buttonStyle(PressScaleStyle())
                        .accessibilityIdentifier("more.\(tile.id)")
                    }
                }
            }
            .padding(.horizontal, Theme.cardInset)
            .padding(.top, 8)
            .padding(.bottom, 24)
        }
        .scrollIndicators(.hidden)
    }
}

/// The agent's connectors: each person signs in to their own account the first time the agent
/// needs it, on a card in the chat.
struct PluginsSheet: View {
    let onAsk: (String) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Plugins")
                .font(.system(size: 22, weight: .semibold))
                .padding(.top, 24)
            Text("Connect an account right in the chat the first time the assistant needs it.")
                .font(.system(size: 15))
                .foregroundStyle(Theme.secondaryText)
            row(icon: "envelope", tint: .red, name: "Gmail", detail: "Search, read and draft email",
                prompt: "Summarize the unread emails in my Gmail.")
            row(icon: "checklist", tint: .indigo, name: "Linear", detail: "Your issues and projects",
                prompt: "What are my most important Linear tickets?")
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 24)
    }

    private func row(icon: String, tint: Color, name: String, detail: String, prompt: String) -> some View {
        Button {
            onAsk(prompt)
        } label: {
            HStack(spacing: 14) {
                Image(systemName: icon)
                    .font(.system(size: 18, weight: .medium))
                    .foregroundStyle(tint)
                    .frame(width: 44, height: 44)
                    .background(Circle().fill(tint.opacity(0.12)))
                VStack(alignment: .leading, spacing: 2) {
                    Text(name).font(.system(size: 17, weight: .semibold)).foregroundStyle(Theme.primaryText)
                    Text(detail).font(.system(size: 14)).foregroundStyle(Theme.secondaryText)
                }
                Spacer()
                Image(systemName: "arrow.up.right")
                    .foregroundStyle(Theme.secondaryText)
            }
            .padding(14)
            .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(Theme.pill.opacity(0.6)))
        }
        .buttonStyle(PressScaleStyle())
    }
}

struct PressScaleStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(Theme.chromeSpring, value: configuration.isPressed)
    }
}
