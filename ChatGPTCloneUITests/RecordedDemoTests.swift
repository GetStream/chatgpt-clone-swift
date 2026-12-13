import XCTest

/// Plays, on an iPhone, the steps of a screen recording of ChatGPT at the moments they come in
/// it, so a recording of this app's screen can play beside it: the deck opened and closed by
/// hand, the "+" menu opened and closed, and "which model are you?" typed and asked, as the
/// recording types it, two words taken from the keyboard's suggestions. The answer is live, from
/// the agent's model.
///
/// It asks the agent on the router, so it plays only when asked to:
///
/// ```bash
/// TEST_RUNNER_RECORD_DEMO=1 xcodebuild test -scheme ChatGPTClone \
///   -destination 'id=<the iPhone>' -only-testing:ChatGPTCloneUITests/RecordedDemoTests
/// ```
///
/// Its touches are placed for a 393-pt-wide iPhone with the English keyboard, in light mode.
final class RecordedDemoTests: XCTestCase {
    func testPlaysTheRecordedSteps() throws {
        guard ProcessInfo.processInfo.environment["RECORD_DEMO"] == "1" else {
            throw XCTSkip("Asks the live agent: set TEST_RUNNER_RECORD_DEMO=1 to play it.")
        }
        let app = XCUIApplication()
        app.launch()
        let deck = app.buttons["deck.expand"]
        XCTAssertTrue(deck.waitForExistence(timeout: 15))
        XCTAssertEqual(app.windows.firstMatch.frame.width, 393, "The touches are placed for a 393-pt-wide iPhone.")

        // ChatGPT's keyboard had been up before its recording, and rises as the composer is let
        // go. An app's first keyboard comes 0.2 to 0.4 s later, so it is shown and put away once
        // before the steps start.
        let screen = app.coordinate(withNormalizedOffset: .zero)
        screen.withOffset(CGVector(dx: 196.5, dy: 750)).tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 5))
        screen.withOffset(CGVector(dx: 196.5, dy: 250)).tap()
        expectation(for: NSPredicate(format: "exists == false"), evaluatedWith: app.keyboards.firstMatch)
        waitForExpectations(timeout: 5)
        XCTAssertTrue(deck.waitForExistence(timeout: 5))
        Thread.sleep(forTimeInterval: 1.5)

        let stack = CGPoint(x: deck.frame.midX, y: deck.frame.midY)
        let plus = app.buttons["composer.plus"].frame
        Thread.sleep(forTimeInterval: 1.25)

        try play(Self.recordedTouches(stack: stack, plus: plus))

        XCTAssertTrue(app.staticTexts["which model are you?"].waitForExistence(timeout: 5))
        let answer = app.staticTexts.containing(NSPredicate(format: "label CONTAINS[c] 'grok'")).firstMatch
        XCTAssertTrue(answer.waitForExistence(timeout: 20), "The agent's model should say it is Grok.")
        Thread.sleep(forTimeInterval: 6)
    }

    /// Every touch of the recording, at its times.
    private static func recordedTouches(stack: CGPoint, plus: CGRect) -> [Touch] {
        var touches: [Touch] = []
        func tap(_ point: CGPoint, down: TimeInterval, up: TimeInterval) {
            touches.append(Touch(path: [(down, point)], up: up))
        }
        /// A key, or a suggestion, whose letter shows at `lands`: let go a frame or two before,
        /// as the keyboard writes on lifting.
        func type(_ key: CGPoint, lands: TimeInterval) {
            tap(key, down: lands - 0.1, up: lands - 0.03)
        }

        // The stack, lifted: the greeting follows the finger one to one, as it does in ChatGPT,
        // so the finger goes where the recording's greeting went.
        var lift = Touch(path: [(1.25, stack), (1.4, CGPoint(x: stack.x, y: stack.y - 11))], up: 3.13)
        for (frame, top) in openingGreeting.enumerated() {
            let point = CGPoint(x: stack.x, y: stack.y - (restingTop - top))
            lift.path.append((openingStart + Double(frame) / 60, point))
        }
        lift.path = straightened(lift.path)
        touches.append(lift)

        // The open deck, pulled down past its top: the greeting follows the finger back down,
        // then, past the stack, less and less, and springs back when let go.
        let start = CGPoint(x: 196.5, y: 330)
        // The deck follows the finger from where the app first hears it move, past 4 pt.
        let slop: CGFloat = 4.5
        let travel = restingTop - openTop
        var pull = Touch(path: [(3.85, start), (3.983, CGPoint(x: start.x, y: start.y + slop))], up: 0)
        for (frame, top) in closingGreeting.enumerated() {
            let past = top <= restingTop ? top - openTop : travel + unresisted(top - restingTop, limit: 60)
            pull.path.append((closingStart + Double(frame) / 60, CGPoint(x: start.x, y: start.y + slop + past)))
        }
        pull.up = pull.path.last!.0 + 1.0 / 60
        pull.path = straightened(pull.path)
        touches.append(pull)

        // The "+" menu, opened, then closed by a tap beside it.
        // Each tap lifts as early as this app answers it later than ChatGPT, so what it does
        // shows at the same moment: "+" 0.05 s, the composer's keyboard 0.13 s, send 0.05 s.
        tap(CGPoint(x: plus.midX, y: plus.midY), down: 7.35, up: 7.6)
        tap(CGPoint(x: 330, y: 620), down: 9.17, up: 9.27)
        // The composer, which opens into a card over the keyboard.
        tap(CGPoint(x: 196.5, y: 750), down: 10.02, up: 10.37)

        // "whi", then "which" from the suggestions; "model are yo", then "you"; then "?".
        let keys = keyboard
        type(keys["w"]!, lands: 12.767)
        type(keys["h"]!, lands: 12.95)
        type(keys["i"]!, lands: 13.167)
        type(keys["suggestion"]!, lands: 13.783)
        type(keys["m"]!, lands: 14.333)
        type(keys["o"]!, lands: 14.633)
        type(keys["d"]!, lands: 14.8)
        type(keys["e"]!, lands: 15.0)
        type(keys["l"]!, lands: 15.083)
        type(keys["space"]!, lands: 15.367)
        type(keys["a"]!, lands: 15.75)
        type(keys["r"]!, lands: 16.017)
        type(keys["e"]!, lands: 16.2)
        type(keys["space"]!, lands: 16.3)
        type(keys["y"]!, lands: 16.75)
        type(keys["o"]!, lands: 16.8)
        type(keys["suggestion"]!, lands: 18.117)
        tap(keys["123"]!, down: 18.45, up: 18.52)
        type(keys["?"]!, lands: 18.983)
        tap(keys["send"]!, down: 19.33, up: 19.47)

        return touches
    }

    /// Plays `touches`, each at its time from the first.
    private func play(_ touches: [Touch]) throws {
        // XCTest plays one script at a time, each about 0.25 s after the one before is done, so
        // a touch too soon after the one before it joins its script: it then goes down as that
        // one lifts, and is held until it lifts at its own time.
        var scripts: [[Touch]] = []
        for touch in touches {
            if let last = scripts.last?.last, touch.down < last.up + Self.scriptGap {
                scripts[scripts.count - 1].append(touch)
            } else {
                scripts.append([touch])
            }
        }

        let first = touches[0].down
        let clock = Date()
        for touches in scripts {
            let start = touches[0].down
            while Date().timeIntervalSince(clock) < start - first {
                Thread.sleep(forTimeInterval: 0.0005)
            }
            let late = Date().timeIntervalSince(clock) - (start - first)
            if late > 0.01 { print(String(format: "The touch at %.3f s started %.3f s late.", start, late)) }
            let script = TouchScript()
            var lifted: TimeInterval?
            // Each point a finger moves through costs XCTest a little time, so the rest of the
            // script comes that much sooner.
            var cost: TimeInterval = 0
            for touch in touches {
                // A joined touch goes down as the one before lifts, as XCTest plays it anyway.
                let down = lifted.map { $0 + Self.touchGap } ?? touch.down
                script.down(at: touch.path[0].1, time: down - start)
                for (time, point) in touch.path.dropFirst() where time > down {
                    cost += Self.pointCost
                    script.move(to: point, time: time - start - cost)
                }
                script.up(at: touch.up - start - cost)
                lifted = touch.up
            }
            try script.run()
        }

    }

    /// A touch, at the recording's times: where it goes down and moves, and when it lifts.
    private struct Touch {
        var path: [(TimeInterval, CGPoint)]
        var up: TimeInterval
        var down: TimeInterval { path[0].0 }
    }

    /// How long after a script's last touch lifts the next script can start: XCTest is done
    /// with one about 0.25 s after it.
    private static let scriptGap: TimeInterval = 0.3
    /// How much later XCTest plays the rest of a touch for each point it moves through, as
    /// measured from when the app is told the finger moved.
    private static let pointCost: TimeInterval = 0.003
    /// How long after a touch lifts XCTest puts down the next in the same script, as measured
    /// from when the keys' letters show.
    private static let touchGap: TimeInterval = 0.005

    /// Where the greeting's words start at rest, and with the deck open, in points from the top
    /// of the screen, in the recording and in this app alike.
    private static let restingTop: CGFloat = 343
    private static let openTop: CGFloat = 134

    /// The greeting's top in each frame of the recording, at 60 a second, as the finger lifts
    /// the stack, from 1.417 s, and pulls the open deck down, from 4 s.
    private static let openingStart: TimeInterval = 1.417
    private static let openingGreeting: [CGFloat] = [
        331, 328, 325, 322, 320, 318, 317, 316, 315, 314, 314, 313, 312, 311, 310, 309, 309, 308, 307, 306,
        305, 304, 303, 302, 301, 299, 298, 297, 296, 294, 293, 291, 290, 288, 287, 285, 283, 282, 280, 279,
        277, 276, 274, 273, 272, 271, 270, 268, 268, 267, 265, 264, 263, 261, 260, 258, 256, 254, 252, 250,
        248, 245, 243, 240, 238, 236, 233, 231, 229, 227, 224, 222, 220, 217, 214, 212, 208, 206, 202, 199,
        196, 192, 189, 185, 182, 178, 175, 171, 167, 164, 161, 158, 154, 152, 150, 147, 145, 144, 142, 140,
        138, 136, 134,
    ]
    private static let closingStart: TimeInterval = 4
    private static let closingGreeting: [CGFloat] = [
        134, 135, 136, 138, 139, 140, 141, 142, 143, 144, 144, 145, 146, 147, 149, 150, 151, 152, 154, 155,
        157, 158, 160, 162, 164, 165, 167, 169, 171, 173, 174, 176, 177, 178, 180, 181, 182, 183, 184, 185,
        186, 187, 188, 189, 191, 192, 195, 197, 199, 201, 203, 206, 208, 210, 213, 215, 217, 220, 222, 224,
        226, 228, 230, 232, 234, 235, 237, 238, 240, 242, 244, 246, 247, 249, 251, 253, 255, 258, 260, 261,
        263, 265, 266, 268, 269, 271, 273, 274, 276, 278, 281, 284, 287, 291, 294, 297, 300, 303, 306, 308,
        311, 312, 314, 315, 316, 317, 318, 319, 320, 321, 321, 322, 323, 324, 324, 325, 326, 327, 329, 330,
        331, 333, 335, 337, 340, 343, 344, 346, 347, 348, 350, 351, 352, 353, 353, 354, 355, 356, 356, 357,
        358, 359, 360, 362, 363, 366, 368, 369,
    ]

    /// `path` with only the points needed to keep within `tolerance` of it, straight between
    /// them: XCTest moves the finger smoothly from point to point by itself, and each point
    /// costs it about 3 ms, so a point a frame plays a drag 0.3 s slower than it is.
    private static func straightened(_ path: [(TimeInterval, CGPoint)], tolerance: CGFloat = 1) -> [(TimeInterval, CGPoint)] {
        guard path.count > 2, let first = path.first, let last = path.last else { return path }
        var farthest = 0
        var distance: CGFloat = 0
        for index in 1..<(path.count - 1) {
            let (time, point) = path[index]
            let share = (time - first.0) / (last.0 - first.0)
            let along = first.1.y + (last.1.y - first.1.y) * share
            if abs(point.y - along) > distance {
                distance = abs(point.y - along)
                farthest = index
            }
        }
        guard distance > tolerance else { return [first, last] }
        return straightened(Array(path[...farthest]), tolerance: tolerance).dropLast()
            + straightened(Array(path[farthest...]), tolerance: tolerance)
    }

    /// How far a finger goes past the stack to move the deck `distance` against the app's
    /// resistance: the inverse of `resisted` in the SDK's `SuggestionCardDeck`.
    private static func unresisted(_ distance: CGFloat, limit: CGFloat) -> CGFloat {
        limit * distance / (limit - distance)
    }

    /// The middle of each key touched, on a 393-pt-wide iPhone's English keyboard, as XCTest
    /// reports their frames: letters, the space bar and "123", "?" on the numbers, the middle
    /// suggestion, and the composer card's send button over the keyboard.
    private static let keyboard: [String: CGPoint] = [
        "w": CGPoint(x: 62.3, y: 602), "e": CGPoint(x: 101, y: 602), "r": CGPoint(x: 139.7, y: 602),
        "y": CGPoint(x: 216.8, y: 602), "i": CGPoint(x: 294, y: 602), "o": CGPoint(x: 332.7, y: 602),
        "a": CGPoint(x: 43, y: 656), "d": CGPoint(x: 120.3, y: 656), "h": CGPoint(x: 236, y: 656),
        "l": CGPoint(x: 352, y: 656), "m": CGPoint(x: 313.3, y: 710),
        "space": CGPoint(x: 197.5, y: 764), "123": CGPoint(x: 28.7, y: 764), "?": CGPoint(x: 197.5, y: 710),
        "suggestion": CGPoint(x: 196.5, y: 549.5),
        "send": CGPoint(x: 357.5, y: 489),
    ]
}
