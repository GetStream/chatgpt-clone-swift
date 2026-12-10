import SwiftUI

@main
struct ChatGPTCloneApp: App {
    init() {
        // On the main actor, before any of the SDK's views show.
        Theme.applyAgentsAppearance()
    }

    var body: some Scene {
        WindowGroup {
            RootView()
        }
    }
}
