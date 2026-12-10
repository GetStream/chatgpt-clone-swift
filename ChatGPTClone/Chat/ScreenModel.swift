import Observation
import SwiftUI

/// The tabs under the composer.
enum AppTab: String, CaseIterable, Identifiable {
    case home, dot, more

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .home: "house.fill"
        case .dot: "face.smiling"
        case .more: "circle.grid.2x2"
        }
    }

    var title: String {
        switch self {
        case .home: "Home"
        case .dot: "Meet your dot"
        case .more: "More"
        }
    }
}

/// What the "+" menu offers.
enum PlusMenuItem: String, CaseIterable, Identifiable {
    case camera, photos, files, plugins

    var id: String { rawValue }

    var title: String {
        switch self {
        case .camera: "Camera"
        case .photos: "Photos"
        case .files: "Files"
        case .plugins: "Plugins"
        }
    }

    var icon: String {
        switch self {
        case .camera: "camera"
        case .photos: "photo"
        case .files: "paperclip"
        case .plugins: "at"
        }
    }
}

/// Where the latest reply is in its pace: too soon for anything, its dot, the dot going, or the
/// reply itself.
enum ReplyPace {
    case early, dot, leaving, shown
}

/// The chrome of one conversation screen: what is open over it. The conversation itself is the
/// SDK's `AgentSessionState`, which the screen owns beside this.
@MainActor
@Observable
final class ScreenModel {
    /// How the home deck rests: folded into a stack, or open as a list.
    private(set) var deck: DeckForm = .stack
    var isDeckExpanded: Bool { deck == .list }
    var isPlusMenuOpen = false
    var isCameraShown = false
    var isFileImporterShown = false
    var isPluginsShown = false
    var isVoiceShown = false
    /// Where the composer is on screen, in global coordinates: the "+" menu opens out of it.
    var composerFrame: CGRect = .zero
    /// Where the composer's field is, in global coordinates: a question sent from it glides from
    /// there to its bubble.
    var fieldFrame: CGRect = .zero
    /// The question on its way from the composer to its bubble.
    var flight: QuestionFlight?
    /// Whether a conversation shows rather than the home screen: the composer then asks to
    /// "Send a message".
    var isInConversation = false
    /// How far along the latest reply is, paced as the reference's: see `paceReply()`.
    private(set) var replyPace: ReplyPace = .shown
    @ObservationIgnored private var pacing: Task<Void, Never>?

    /// Paces the reply to a question just sent as ChatGPT's: its dot comes a second after the
    /// question goes, and the reply shows no sooner than ChatGPT's does, the dot shrinking away
    /// first, even when it is ready sooner. A reply that takes longer shows when it comes.
    func paceReply() {
        pacing?.cancel()
        replyPace = .early
        pacing = Task { [weak self] in
            for (delay, pace) in [(0.76, ReplyPace.dot), (0.57, .leaving), (0.33, .shown)] {
                try? await Task.sleep(for: .seconds(delay))
                guard !Task.isCancelled else { return }
                self?.replyPace = pace
            }
        }
    }

    /// Opens or closes the deck. A tap animates it here; by hand, the home screen has already
    /// moved the cards with the finger and settles them itself, and this only says where the
    /// deck is now.
    func setDeckExpanded(_ expanded: Bool, byHand: Bool = false) {
        guard expanded != isDeckExpanded else { return }
        let form: DeckForm = expanded ? .list : .stack
        if byHand {
            deck = form
        } else {
            // Closing folds the deck back as a finger would, settling the stack in the middle.
            withAnimation(expanded ? Theme.deckOpenSpring : Theme.homeSettleSpring) { deck = form }
        }
    }

    func setPlusMenuOpen(_ open: Bool) {
        guard open != isPlusMenuOpen else { return }
        withAnimation(open ? Theme.menuOpen : Theme.menuClose) { isPlusMenuOpen = open }
    }
}

/// A question gliding from the composer to its bubble, as in the reference: its words leave the
/// field as it is sent, and the bubble grows in around them where they land.
struct QuestionFlight: Equatable {
    let text: String
    /// Where the words were in the composer, in global coordinates.
    let from: CGRect
    /// Where the question's bubble is, in global coordinates, once the list has placed it.
    var to: CGRect?
}
