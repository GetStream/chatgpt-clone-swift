import StreamAgentsUI
import StreamAgentsVoice
import SwiftUI

/// Voice mode over the conversation, from the top bar's waveform: the SDK's `VoiceView` on the
/// conversation's own session, so what is said lands in the chat. Hanging up returns to it.
struct VoiceScreen: View {
    @ObservedObject var state: AgentSessionState
    let onClose: () -> Void

    var body: some View {
        // Typed, so Swift knows it runs on the main actor, as the factory needs.
        let leave: @MainActor () -> Void = {
            state.voice.hangUp()
            onClose()
        }
        VoiceView(
            state: state.voice,
            visual: .glow,
            autoStart: true,
            containerColor: Theme.background,
            viewFactory: VoiceScreenFactory(title: "Voice", onClose: leave)
        )
    }
}

/// "Meet your dot": the Dot tab, the agent's voice before a call, started from its own button.
struct DotView: View {
    @ObservedObject var state: AgentSessionState

    var body: some View {
        VoiceView(
            state: state.voice,
            visual: .glow,
            autoStart: false,
            containerColor: .clear,
            viewFactory: VoiceScreenFactory(title: nil, onClose: nil)
        )
        .onDisappear {
            if state.voice.isActive { state.voice.hangUp() }
        }
    }
}

/// The voice screen's top bar and controls: a glass X in the reference's place, and the SDK's
/// controls, whose hang-up also leaves.
private struct VoiceScreenFactory: VoiceViewFactory {
    let title: String?
    let onClose: (@MainActor () -> Void)?

    @ViewBuilder
    func makeTopBar(options: VoiceTopBarOptions) -> some View {
        if let onClose {
            HStack {
                Button(action: onClose) {
                    Image(systemName: "xmark")
                        .font(.system(size: 17, weight: .medium))
                        .foregroundStyle(Theme.primaryText)
                        .frame(width: Theme.topButtonSize, height: Theme.topButtonSize)
                }
                .buttonStyle(.plain)
                .glassEffect(.regular.interactive(), in: .circle)
                .accessibilityLabel("Back to chat")
                Spacer()
                if let title {
                    Text(title).font(.system(size: 17, weight: .semibold))
                    Spacer()
                    Color.clear.frame(width: Theme.topButtonSize, height: 1)
                }
            }
            .padding(.horizontal, Theme.screenInset)
            .padding(.top, 4)
        } else {
            VStack(spacing: 6) {
                Text("Meet your dot")
                    .font(.system(size: 28, weight: .semibold))
                Text("Talk it through. It listens, answers out loud and keeps the chat.")
                    .font(.system(size: 16))
                    .foregroundStyle(Theme.secondaryText)
                    .multilineTextAlignment(.center)
            }
            .padding(.horizontal, 32)
            .padding(.top, 24)
        }
    }

    func makeControls(options: ControlsOptions) -> some View {
        VoiceControls(state: options.state, onStart: options.onStart, onHangUp: {
            options.state.hangUp()
            onClose?()
        })
    }
}
