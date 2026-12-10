import Combine
import StreamAgentsUI
import SwiftUI
import UIKit

/// The question on its way from the composer to its bubble, over the whole screen, as in the
/// reference: as it is sent, its words glide from the field to where the bubble shows them,
/// turning the bubble's blue as the bubble grows in around them. Once they are there, the list's
/// own bubble, hidden until then, takes their place.
struct QuestionFlightLayer: View {
    let model: ScreenModel

    var body: some View {
        GeometryReader { proxy in
            if let flight = model.flight {
                FlyingQuestion(flight: flight, origin: proxy.frame(in: .global).origin) {
                    model.flight = nil
                }
            }
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

private struct FlyingQuestion: View {
    let flight: QuestionFlight
    /// Where the layer is, in global coordinates.
    let origin: CGPoint
    let onLanded: () -> Void

    @StateObject private var clock = GlideClock()

    /// How long the glide is shown for: by then it is within a point of the bubble.
    private static let duration: TimeInterval = 0.45

    var body: some View {
        let progress = Self.progress(at: clock.time)
        let shade = Self.shade(at: clock.time)
        let to = flight.to ?? flight.from
        Text(flight.text)
            .font(.system(size: 17))
            .foregroundStyle(Theme.primaryText.mix(with: Color(Theme.userBubbleText), by: shade))
            .fixedSize()
            .padding(.horizontal, 16)
            .frame(height: lerp(flight.from.height, to.height, progress))
            .background(
                Color(Theme.userBubble).opacity(shade),
                in: RoundedRectangle(cornerRadius: AIAppearance.shared.tokens.layout.radius2xl, style: .continuous)
            )
            // The point of the bubble that follows the path: its leading edge, which holds the
            // words where they were in the field, sliding to its trailing edge, which lands on
            // the bubble's. The size it needs comes from the layout, so it shows at once.
            .alignmentGuide(.leading) { $0.width * progress }
            .alignmentGuide(.top) { $0.height / 2 }
            .frame(width: 0, height: 0, alignment: .topLeading)
            .position(
                x: lerp(flight.from.minX - 16, to.maxX, progress) - origin.x,
                y: lerp(flight.from.midY, to.midY, progress) - origin.y
            )
            .onChange(of: flight.to != nil, initial: true) { _, isPlaced in
                if isPlaced { clock.run() }
            }
            .onChange(of: clock.time >= Self.duration) { _, landed in
                if landed { onLanded() }
            }
            .task(id: flight.to == nil) {
                guard flight.to == nil else { return }
                // Nowhere to land: a question that could not be sent never gets a bubble.
                try? await Task.sleep(for: .seconds(1.5))
                if !Task.isCancelled { onLanded() }
            }
            .onDisappear { clock.stop() }
    }

    /// How far along the path the words are, `time` seconds in: a critically damped spring with
    /// a response of a third of a second, fitted to the reference frame by frame.
    private static func progress(at time: TimeInterval) -> CGFloat {
        let phase = 2 * .pi / 0.33 * max(0, time)
        return 1 - (1 + phase) * exp(-phase)
    }

    /// How far the bubble has grown in, and the words turned its blue: from 0.12 s to 0.24 s,
    /// easing out.
    private static func shade(at time: TimeInterval) -> CGFloat {
        let x = min(max((time - 0.12) / 0.12, 0), 1)
        return 1 - (1 - x) * (1 - x)
    }

    private func lerp(_ a: CGFloat, _ b: CGFloat, _ t: CGFloat) -> CGFloat {
        a + (b - a) * t
    }
}

/// The glide's time, counted in the screen's frames from the first one drawn once the bubble is
/// placed. Sending puts the conversation on the screen, and no frame is drawn while that is
/// built: an animation's clock would run on through that time, and the words would show up
/// landed. This one only starts on the next frame.
private final class GlideClock: NSObject, ObservableObject {
    @Published private(set) var time: TimeInterval = 0

    private var link: CADisplayLink?
    private var start: CFTimeInterval?

    func run() {
        guard link == nil else { return }
        let link = CADisplayLink(target: self, selector: #selector(tick))
        link.preferredFrameRateRange = CAFrameRateRange(minimum: 60, maximum: 120, preferred: 120)
        link.add(to: .main, forMode: .common)
        self.link = link
    }

    /// Lets the clock go: the display link holds it until then.
    func stop() {
        link?.invalidate()
        link = nil
    }

    @objc private func tick(_ link: CADisplayLink) {
        let start = start ?? link.targetTimestamp
        self.start = start
        time = link.targetTimestamp - start
    }
}
