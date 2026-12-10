import Foundation

/// Where the agent runs and who this phone is.
///
/// The agent runs on Stream's hosted router, `Backend.defaultURL`, under the Stream app this
/// public API key names. It is the one `agent/` describes, on `xai/grok-4.7`, stored there with
/// the `swift_assistant` sample's `go run ./configure -dir`, the app's `STREAM_API_KEY` and
/// `STREAM_API_SECRET` and no router URL. The app holds no secret, only the public key and this
/// phone's user token.
enum Config {
    /// The Stream app's public `STREAM_API_KEY`: the hosted router, the conversations' channels and
    /// the calls all go by it.
    static let streamAPIKey = ""

    /// `userID`'s Stream user token, signed with the app's secret on 2026-12-10 and good until
    /// 2027-03-10. It is the user's credential, so this build only goes to its owner's phone.
    /// Sign a new one with `scripts/sign-token.sh`.
    static let streamToken = ""

    /// The agent `go run ./configure` stored, by the name in `agent/agent.yaml`.
    static let agentName = "chatgpt_clone"

    /// Who this phone is. Every conversation in the sidebar is theirs.
    static let userID = "juno-owner"
    static let userName = "Martin"

    /// The scheme a connector's sign-in sheet comes back to. The router takes an app's own
    /// scheme only in reverse-domain form.
    static let callbackScheme = "io.getstream.chatgptclone"
    static let returnURL = URL(string: callbackScheme + ":/connected")!
}
