import Foundation
import StreamAgentsCore

/// The one `StreamAgents` client of the app, on Stream's hosted router, signed in as
/// `Config.userID` once, at launch.
enum Assistant {
    static let agents: StreamAgents = {
        let agents = StreamAgents(apiKey: Config.streamAPIKey)
        agents.setUser(User(id: Config.userID, name: Config.userName), token: Config.streamToken)
        return agents
    }()

    /// The agent's conversations: opening, listing, searching and deleting them.
    static var sessions: Sessions { agents.agent(Config.agentName).sessions }

    /// Opens the session a screen shows: the conversation `id` carries on, or a new one.
    static func openSession(id: String?, incognito: Bool) async throws -> AgentSession {
        if let id {
            let session = try await sessions.attach(id, tools: DeviceTools.all, start: false)
            Task { await session.start() }
            return session
        }
        var options = SessionOptions(agent: Config.agentName, tools: DeviceTools.all)
        options.returnURL = Config.returnURL
        // The app has no generative-UI renderers, so replies come as Markdown.
        options.ui = false
        options.timezone = TimeZone.current.identifier
        if incognito {
            options.incognito = true
        }
        return try await sessions.create(options)
    }
}
