#if DEBUG
import Foundation
import StreamAgentsCore
import StreamAgentsVoice

/// For UI tests and design work without the router: `-previewMode` launches every conversation
/// on the SDK's `AgentSessionState.preview`, which shows what is asked and streams a canned
/// Markdown answer a word at a time. Debug builds only.
enum PreviewMode {
    static var isOn: Bool { ProcessInfo.processInfo.arguments.contains("-previewMode") }

    @MainActor
    static func state() -> AgentSessionState {
        // The preview's voice waits for its start button, as a live one does.
        .preview(messages: [], voice: .preview(phase: .idle), reply: { question in
            try await Task.sleep(for: .milliseconds(900))
            return """
                Here's a quick take on **\(question.prefix(60))**:

                1. **Start small.** Pick the one thing that matters most today.
                2. **Block the time.** Put it on your calendar before anything else lands there.
                3. **Check in later.** Ask me again this afternoon and we'll adjust.

                Want me to turn this into a checklist?
                """
        })
    }
}
#endif
