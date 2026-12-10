import Foundation
import Observation
import StreamAgentsCore

/// This person's conversations with the agent, most recently answered first. The router keeps
/// and titles them; this only reads the list, or searches it by title.
@MainActor
@Observable
final class Conversations {
    private(set) var items: [Session] = []
    private(set) var failure: String?
    private(set) var hasLoaded = false
    var searchText = ""

    /// How many reads were asked for, so an older answer arriving late is dropped.
    @ObservationIgnored private var reads = 0

    func reload() async {
        reads += 1
        let read = reads
        do {
            let page = searchText.isEmpty
                ? try await Assistant.sessions.query(limit: 50)
                : try await Assistant.sessions.search(searchText, limit: 50)
            guard read == reads else { return }
            // Only a conversation kept in Stream Chat can be opened again as a chat.
            items = page.items.filter { !$0.conversationID.isEmpty }
            failure = nil
        } catch is CancellationError {
        } catch {
            guard read == reads else { return }
            failure = error.localizedDescription
        }
        hasLoaded = true
    }

    func delete(_ session: Session) async {
        items.removeAll { $0.id == session.id }
        do {
            try await Assistant.sessions.delete(session.id)
        } catch {
            failure = error.localizedDescription
            await reload()
        }
    }

    func title(of id: String?) -> String? {
        guard let id, let session = items.first(where: { $0.id == id }), !session.title.isEmpty else { return nil }
        return session.title
    }
}
