import XCTest

/// Walks the app on the SDK's preview session, so it runs without the router. Each step
/// prints when it starts, to find it again in a screen recording.
final class ChatGPTCloneUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments = ["-previewMode"]
        app.launch()
    }

    /// The deck, opened and closed by tapping and by hand, the "+" menu, the sidebar, writing,
    /// sending and the reply, and Dot from the sidebar, opened with the edge swipe, over the
    /// conversation.
    func testMainInteractions() {
        let deck = app.buttons["deck.expand"]
        XCTAssertTrue(deck.waitForExistence(timeout: 10))
        pause(1.5)

        step("expand")
        deck.tap()
        XCTAssertTrue(app.buttons["deck.action.day"].waitForExistence(timeout: 3))
        pause(2)

        step("collapse")
        // As in the reference, there is no X: the open deck closes by hand, pulled down.
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.3)).press(
            forDuration: 0.05,
            thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.62)),
            withVelocity: 700,
            thenHoldForDuration: 0
        )
        XCTAssertTrue(deck.waitForExistence(timeout: 3))
        pause(2)

        step("swipeopen")
        // A finger moving the stack up opens it when let go.
        deck.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).press(
            forDuration: 0.05,
            thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.3)),
            withVelocity: 500,
            thenHoldForDuration: 0
        )
        XCTAssertTrue(app.buttons["deck.action.day"].waitForExistence(timeout: 3))
        pause(2)

        step("pullclose")
        // Pulled down from its top, the open deck closes when let go.
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.3)).press(
            forDuration: 0.05,
            thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.62)),
            withVelocity: 700,
            thenHoldForDuration: 0
        )
        XCTAssertTrue(deck.waitForExistence(timeout: 3))
        pause(2.5)

        step("plusopen")
        app.buttons["composer.plus"].tap()
        XCTAssertTrue(app.buttons["plus.photos"].waitForExistence(timeout: 3))
        pause(2)

        step("plusclose")
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.3)).tap()
        XCTAssertTrue(app.buttons["plus.photos"].waitForNonExistence(timeout: 3))
        pause(2)

        step("sideopen")
        app.buttons["topbar.leading"].tap()
        XCTAssertTrue(app.buttons["sidebar.new"].waitForExistence(timeout: 3))
        pause(2)

        step("sideclose")
        app.buttons["sidebar.home"].tap()
        XCTAssertTrue(app.buttons["sidebar.new"].waitForNonExistence(timeout: 3))
        pause(2)

        step("focus")
        let input = app.descendants(matching: .any)["composer.input"].firstMatch
        input.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 3))
        pause(2)

        step("unfocus")
        // A tap on the home screen puts the keyboard away, and the deck comes back.
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.2)).tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForNonExistence(timeout: 3))
        XCTAssertTrue(deck.waitForExistence(timeout: 3))
        pause(2)

        step("type")
        input.tap()
        input.typeText("What should I focus on today?")
        XCTAssertTrue(app.buttons["composer.send"].waitForExistence(timeout: 3))
        pause(1.5)

        step("send")
        app.buttons["composer.send"].tap()
        XCTAssertTrue(app.descendants(matching: .any)["conversation.list"].waitForExistence(timeout: 5))
        let reply = app.staticTexts.containing(NSPredicate(format: "label CONTAINS 'checklist'")).firstMatch
        XCTAssertTrue(reply.waitForExistence(timeout: 15))
        pause(2)

        step("latest")
        let latest = app.buttons.containing(NSPredicate(format: "label CONTAINS[c] 'latest'")).firstMatch
        if latest.exists { latest.tap() }
        pause(1.5)

        step("keyboard")
        // Drags the reply down onto the keyboard, which takes it away.
        app.descendants(matching: .any)["conversation.list"].firstMatch
            .coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.2))
            .press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.97)))
        XCTAssertTrue(app.keyboards.firstMatch.waitForNonExistence(timeout: 3))
        pause(2)

        step("sidebardot")
        // A swipe in from the leading edge opens the sidebar.
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.01, dy: 0.45))
            .press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.7, dy: 0.45)))
        XCTAssertTrue(app.buttons["sidebar.dot"].waitForExistence(timeout: 3))
        app.buttons["sidebar.dot"].tap()
        XCTAssertTrue(app.buttons["Start voice call"].waitForExistence(timeout: 3))
        pause(1.5)
        step("end")
    }

    /// The deck following a finger slowly all the way open, held there, and all the way closed:
    /// it opens and closes when let go there. Recorded, it compares with the reference at equal
    /// progress.
    func testDeckFollowsTheFinger() {
        let deck = app.buttons["deck.expand"]
        let open = app.buttons["deck.action.day"]
        XCTAssertTrue(deck.waitForExistence(timeout: 10))
        pause(1)

        step("liftslow")
        deck.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).press(
            forDuration: 0.1,
            thenDragTo: deck.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: -3.4)),
            withVelocity: 120,
            thenHoldForDuration: 0.8
        )
        XCTAssertTrue(open.waitForExistence(timeout: 3))
        pause(2)

        step("pullslow")
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.25)).press(
            forDuration: 0.1,
            thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.58)),
            withVelocity: 120,
            thenHoldForDuration: 0.8
        )
        XCTAssertTrue(deck.waitForExistence(timeout: 3))
        XCTAssertFalse(open.exists)
        pause(2)
        step("end")
    }

    /// The deck's gestures that should not open or close it, and a pull after scrolling.
    func testDeckGesturesThatDontCommit() {
        let deck = app.buttons["deck.expand"]
        let open = app.buttons["deck.action.day"]
        XCTAssertTrue(deck.waitForExistence(timeout: 10))
        pause(1)

        step("shortlift")
        // Moved up a little and let go, the stack folds back.
        deck.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).press(
            forDuration: 0.05,
            thenDragTo: deck.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.1)),
            withVelocity: 60,
            thenHoldForDuration: 0.1
        )
        pause(1.5)
        XCTAssertTrue(deck.exists)
        XCTAssertFalse(open.exists)

        step("open")
        deck.tap()
        XCTAssertTrue(open.waitForExistence(timeout: 3))
        pause(1.5)

        step("shortpull")
        // Pulled down a little and let go, the open deck stays open.
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.3)).press(
            forDuration: 0.05,
            thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.35)),
            withVelocity: 60,
            thenHoldForDuration: 0.1
        )
        pause(1.5)
        XCTAssertTrue(open.exists)
        XCTAssertFalse(deck.exists)

        step("scroll")
        // Scrolled down and most of the way back, the deck stays open, and a pull from there
        // still closes it.
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.7)).press(
            forDuration: 0.05,
            thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.4)),
            withVelocity: 300,
            thenHoldForDuration: 0.3
        )
        pause(1)
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.4)).press(
            forDuration: 0.05,
            thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.62)),
            withVelocity: 300,
            thenHoldForDuration: 0.3
        )
        pause(1.5)
        XCTAssertTrue(open.exists)

        step("pullclose")
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.3)).press(
            forDuration: 0.05,
            thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.62)),
            withVelocity: 700,
            thenHoldForDuration: 0
        )
        XCTAssertTrue(deck.waitForExistence(timeout: 3))
        pause(2)
        step("end")
    }

    /// Dot, More, the Plugins sheet from the "+" menu, and voice mode.
    func testTabsSheetsAndVoice() {
        XCTAssertTrue(app.buttons["tab.dot"].waitForExistence(timeout: 10))
        pause(1)

        step("dot")
        app.buttons["tab.dot"].tap()
        XCTAssertTrue(app.buttons["Start voice call"].waitForExistence(timeout: 3))
        pause(2)

        step("more")
        app.buttons["tab.more"].tap()
        XCTAssertTrue(app.buttons["more.plan"].waitForExistence(timeout: 3))
        pause(2)

        step("home")
        app.buttons["tab.home"].tap()
        XCTAssertTrue(app.buttons["deck.expand"].waitForExistence(timeout: 3))
        pause(1.5)

        step("sidebarnew")
        app.buttons["topbar.leading"].tap()
        XCTAssertTrue(app.buttons["sidebar.new"].waitForExistence(timeout: 3))
        pause(1.5)
        app.buttons["sidebar.new"].tap()
        XCTAssertTrue(app.buttons["sidebar.new"].waitForNonExistence(timeout: 3))
        XCTAssertTrue(app.buttons["deck.expand"].waitForExistence(timeout: 3))
        pause(1.5)

        step("plugins")
        app.buttons["composer.plus"].tap()
        XCTAssertTrue(app.buttons["plus.plugins"].waitForExistence(timeout: 3))
        app.buttons["plus.plugins"].tap()
        XCTAssertTrue(app.staticTexts["Plugins"].waitForExistence(timeout: 3))
        pause(2)
        app.swipeDown(velocity: .fast)
        pause(1.5)

        step("voice")
        app.buttons["topbar.voice"].tap()
        XCTAssertTrue(app.buttons["Back to chat"].waitForExistence(timeout: 5))
        pause(3)
        step("end")
    }

    /// Switching a new conversation to a temporary one keeps what was written, and the switch.
    func testTemporaryChatKeepsTheDraft() {
        let input = app.descendants(matching: .any)["composer.input"].firstMatch
        XCTAssertTrue(input.waitForExistence(timeout: 10))
        pause(1)

        step("draft")
        input.tap()
        input.typeText("Plan my weekend")
        XCTAssertTrue(app.buttons["topbar.incognito"].waitForExistence(timeout: 3))
        pause(1.5)

        step("incognito")
        app.buttons["topbar.incognito"].tap()
        XCTAssertTrue(app.staticTexts["Temporary chat"].waitForExistence(timeout: 3))
        let draft = app.descendants(matching: .any)["composer.input"].firstMatch
        XCTAssertTrue(draft.waitForExistence(timeout: 3))
        XCTAssertEqual(draft.value as? String, "Plan my weekend")
        XCTAssertTrue(app.buttons["topbar.incognito"].exists)
        pause(2)
        step("end")
    }

    /// A photo from the SDK's sheet shows in the composer, comes out again, and goes with a
    /// question. Needs photo access granted to the app on the simulator.
    func testPhotoAttachment() {
        XCTAssertTrue(app.buttons["composer.plus"].waitForExistence(timeout: 10))
        pause(1)

        step("photos")
        addFirstRecentPhoto()
        let remove = app.buttons["Remove photo"]
        XCTAssertTrue(remove.waitForExistence(timeout: 5))
        pause(1.5)

        step("remove")
        remove.tap()
        XCTAssertTrue(remove.waitForNonExistence(timeout: 3))
        pause(1.5)

        step("again")
        addFirstRecentPhoto()
        XCTAssertTrue(remove.waitForExistence(timeout: 5))
        pause(1)

        step("send")
        app.buttons["composer.send"].tap()
        XCTAssertTrue(app.descendants(matching: .any)["conversation.list"].waitForExistence(timeout: 5))
        XCTAssertTrue(remove.waitForNonExistence(timeout: 3))
        pause(4)
        step("end")
    }

    /// Opens the SDK's photo sheet from the "+" menu, picks the first recent photo, and closes
    /// the sheet.
    private func addFirstRecentPhoto() {
        app.buttons["composer.plus"].tap()
        XCTAssertTrue(app.buttons["plus.photos"].waitForExistence(timeout: 3))
        app.buttons["plus.photos"].tap()
        let recents = app.scrollViews.containing(.button, identifier: "camera").firstMatch
        XCTAssertTrue(recents.waitForExistence(timeout: 5))
        recents.buttons.element(boundBy: 1).tap()
        pause(1)
        let grabber = app.buttons["Sheet Grabber"]
        let top = grabber.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 2))
        top.press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.98)))
        XCTAssertTrue(recents.waitForNonExistence(timeout: 3))
    }

    private func step(_ name: String) {
        print("STEP \(name) \(Date().timeIntervalSince1970)")
    }

    private func pause(_ seconds: TimeInterval) {
        Thread.sleep(forTimeInterval: seconds)
    }
}
