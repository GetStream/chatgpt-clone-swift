import StreamAgentsUI
import XCTest
@testable import ChatGPTClone

@MainActor
final class ChatGPTCloneTests: XCTestCase {
    /// A card underlines its highlight in its body; one missing from the body loses the dotted
    /// underline without a sound.
    func testEachCardHighlightsWordsOfItsBody() throws {
        for card in HomeCard.all {
            let highlight = try XCTUnwrap(card.highlight, "\(card.id) underlines nothing")
            XCTAssertNotNil(card.body.range(of: highlight), "\(card.id): \"\(highlight)\" is not in its body")
            XCTAssertFalse(card.prompt.isEmpty, "\(card.id) asks nothing")
        }
        XCTAssertEqual(Set(HomeCard.all.map(\.id)).count, HomeCard.all.count, "card ids repeat")
    }

    /// The composer starts on Instant, and Thinking asks for more reasoning once chosen.
    func testThinkingAsksForHighReasoningOnceChosen() throws {
        let composer = ResponseMode.composerState()
        XCTAssertNil(composer.selectedChatOption)

        let thinking = try XCTUnwrap(composer.chatOptions.first { $0.id == ResponseMode.thinkingID })
        thinking.action()

        XCTAssertEqual(composer.selectedChatOption?.id, ResponseMode.thinkingID)
        XCTAssertEqual(composer.selectedChatOption?.reasoningEffort, "high")
    }
}
