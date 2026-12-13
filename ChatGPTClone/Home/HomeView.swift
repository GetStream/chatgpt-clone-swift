import StreamAgentsUI
import SwiftUI

/// A new conversation before anything is asked: the greeting and the deck of suggestions,
/// centred between the top bar and the composer. The deck, its folding and its gestures are the
/// SDK's `SuggestionCardDeck`.
struct HomeView: View {
    @Binding var isDeckExpanded: Bool
    let isComposing: Bool
    /// Whether something is written: as in the reference, the greeting goes with the first
    /// letter.
    let hasDraft: Bool
    let onAsk: (SuggestionCard) -> Void

    var body: some View {
        SuggestionCardDeck(
            cards: HomeCard.all,
            isExpanded: $isDeckExpanded,
            isComposing: isComposing,
            onSelect: onAsk
        ) {
            Greeting()
                .opacity(hasDraft ? 0 : 1)
                .animation(.easeOut(duration: 0.12), value: hasDraft)
        }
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
