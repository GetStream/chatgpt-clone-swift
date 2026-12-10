# ChatGPT Clone, built with Stream Agents

<p align="center">
  <a href="https://getstream.io/agents/"><img src="https://img.shields.io/badge/Built%20with-Stream%20Agents-005FFF" alt="Built with Stream Agents" /></a>
  <img src="https://img.shields.io/badge/iOS-26%2B-lightblue" alt="iOS 26+" />
  <img src="https://img.shields.io/badge/SwiftUI-Swift%206-orange" alt="SwiftUI, Swift 6" />
</p>

A ChatGPT-style iOS app in SwiftUI, modelled on ChatGPT's current design, with the card deck,
glass menus and voice mode. Under the hood it runs on [Stream Agents](https://getstream.io/agents/):
the chat, the streaming answers and the real-time voice come from the
[Stream Agents Swift SDK](https://github.com/GetStream/stream-agents-swift), and the agent runs
on Stream's hosted router with xAI's Grok (`xai/grok-4.7`).

## See it side by side

ChatGPT is on the left and this app is on the right. Both are asked the same question.

<p align="center">
  <img src="assets/side-by-side.gif" alt="ChatGPT on the left and the Stream Agents clone on the right, asked the same question side by side" width="720" />
</p>

We matched the animations frame by frame against screen recordings of ChatGPT. Tap the stack
of cards to open it, or drag it up: the deck follows your finger the whole way. The first card
grows and the others slide out from under it. Pull the open deck down from its top to close it.

## What's inside

- **Chat from the SDK.** `StreamAgentsUI`'s `MessageList` and `MessageComposer` handle
  streaming Markdown, reasoning, tool steps, approval and sign-in cards, reply actions, errors
  and retry. The app swaps in its own composer input, a glass pill that becomes a card while
  you type.
- **Voice from the SDK.** Voice mode and the Dot tab use `StreamAgentsVoice`'s `VoiceView` on
  the conversation's own session, so voice and chat share one transcript.
- **On-device tools.** Tools on the phone let the agent read your local time and calendar, and
  ask for your location, with an approval card first.
- **The app builds the rest itself.** That means the home screen and its card deck, the glass
  "+" menu, the top bar, the tabs and the sidebar.
- **The agent is a folder.** [`agent/`](agent) holds the agent's model, voice, tools and
  instructions. To switch models, change `llm:` in `agent/agent.yaml` and store the agent
  again. If you do, also update the line in `instructions.md` that says it is Grok.

## Quick links

- [Stream Agents](https://getstream.io/agents/): build chat, voice and vision agents into your
  app, with the hosted router, models and calls included
- [Stream Agents Swift SDK](https://github.com/GetStream/stream-agents-swift): the drop-in
  SwiftUI views and the state this app is built on
- Quickstarts: build an agent and connect an iOS app to it, with the backend in
  [Python](https://getstream.io/agents/docs/quickstart/?client=swift&server=python),
  [Go](https://getstream.io/agents/docs/quickstart/?client=swift&server=go-golang),
  [Node](https://getstream.io/agents/docs/quickstart/?client=swift&server=javascript),
  [Ruby](https://getstream.io/agents/docs/quickstart/?client=swift&server=ruby),
  [PHP](https://getstream.io/agents/docs/quickstart/?client=swift&server=php),
  [.NET](https://getstream.io/agents/docs/quickstart/?client=swift&server=dotnet-csharp) or
  [Rust](https://getstream.io/agents/docs/quickstart/?client=swift&server=rust)
- [Documentation](https://getstream.io/agents/docs/): agents, sessions, tools, connectors and auth
- [State](https://getstream.io/agents/docs/state/?client=swift): build a custom UI on
  `AgentSessionState` and `VoiceState`
- [UI and theming](https://getstream.io/agents/docs/ui/?client=swift): `AIAppearance` and the
  component factories
- [Juno demo app](https://github.com/GetStream/stream-agents-swift/tree/main/DemoApp): a
  complete assistant with chat, voice, device tools, connectors and generative UI
- [`stream-swift` agent skill](https://getstream.io/agent-skills/docs/skills/stream-swift/):
  teaches Claude Code, Cursor or Codex to build with the SDK. Add it with
  `getstream skills stream-swift`, or start from [getstream.io/SKILL.md](https://getstream.io/SKILL.md)
- [MCP server](https://getstream.io/cli/docs/mcp/): gives your coding agent access to your
  Stream apps

## Run it

The app talks to Stream's hosted router, so nothing runs on your Mac. It needs three things from
your own Stream app: the `chatgpt_clone` agent stored in it, its public API key and a user token.
The key and token aren't in this repository. Here's how to get them.

You need the [Stream CLI](https://getstream.io/cli/docs/install/), Go 1.25 or newer,
[XcodeGen](https://github.com/yonaskolb/XcodeGen) and Xcode 26 or newer.

1. **Clone this repository and the SDK side by side.** The SDK's demo app includes the tool that
   stores the agent.

   ```bash
   git clone https://github.com/GetStream/chatgpt-clone-swift.git
   git clone https://github.com/GetStream/stream-agents-swift.git
   cd chatgpt-clone-swift
   ```

2. **Pick or create a Stream app and get its API key.** Running the CLI here links this folder
   to the app. `getstream agents credit` claims $5 of trial credit, which pays for the models and
   calls. `getstream env` writes the app's `STREAM_API_KEY` and `STREAM_API_SECRET` to `.env`.
   Git ignores `.env` and the `.stream/` folder the CLI creates.

   ```bash
   getstream init              # pick or create a Stream app
   getstream agents credit     # shows your balance, then claims $5 of trial credit
   getstream env --target web  # writes STREAM_API_KEY and STREAM_API_SECRET to .env
   ```

3. **Store the agent in your app.** The SDK demo's `configure` tool reads `agent/` and syncs
   it, then turns on the tool steps and skills the app shows. Run it again whenever you change
   `agent/`.

   ```bash
   set -a; source .env; set +a
   cd ../stream-agents-swift/DemoApp
   go run ./configure -dir ../../chatgpt-clone-swift/agent
   cd -
   ```

4. **Mint a user token.** The app signs in as `Config.userID`, which is `juno-owner`. The token
   has to be for the same user:

   ```bash
   getstream token juno-owner --ttl 90d
   ```

   Or sign one with the secret in `.env`, using the script in this repository:

   ```bash
   set -a; source .env; set +a
   scripts/sign-token.sh juno-owner 90
   ```

5. **Add the key and token to the app.** In `ChatGPTClone/Agent/Config.swift`, set
   `streamAPIKey` to the `STREAM_API_KEY` from `.env` and `streamToken` to the token. The API
   secret never goes in the app. The token is a user's credential, so keep this build on your
   own phone and keep both values out of git. You can tell git to ignore your local changes to
   the file:

   ```bash
   git update-index --skip-worktree ChatGPTClone/Agent/Config.swift
   ```

   A production app shouldn't hardcode the token. It should get it from your backend with a
   `UserTokenProvider`, which the SDK calls again when the token expires.

6. **Generate the project and run it** on your iPhone (iOS 26 or newer) or a simulator:

   ```bash
   xcodegen generate
   open ChatGPTClone.xcodeproj
   ```

   `project.yml` signs with team `EHV7XZLAHA`. Change `DEVELOPMENT_TEAM` there to your own team.

## Without the router

In a Debug build, pass the launch argument `-previewMode`. Each conversation then runs on the
SDK's preview session, which streams a canned reply a word at a time. The UI tests use this
mode.

## Tests

The unit tests check the home cards and the Thinking mode. The UI tests walk through the whole
app on the preview session:

- the deck, opened and closed by tapping and by hand, quickly and slowly, and left as it was
  after a short drag;
- the "+" menu;
- the sidebar, opened by tapping and by the edge swipe, and closed by New;
- writing, putting the keyboard away, sending and the reply;
- the tabs, the Plugins sheet and voice mode;
- a photo picked, removed and sent;
- a draft carried into a temporary chat.

```bash
xcodebuild -project ChatGPTClone.xcodeproj -scheme ChatGPTClone \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro' test
```

The photo test needs photo access granted to the app on the simulator:
`xcrun simctl privacy booted grant photos io.getstream.chatgptclone`.

Each UI test prints a `STEP` line with a timestamp as it starts each step, then pauses. This lets
you compare a screen recording of the run with the reference recording, step by step.
`RecordedDemoTests` plays the reference recording's steps on a real phone, for the side-by-side
video above. It's skipped unless `TEST_RUNNER_RECORD_DEMO=1` is set.

## Build your own

This whole app is a SwiftUI front end on top of Stream Agents. To build your own AI assistant,
support bot or voice agent, start at [getstream.io/agents](https://getstream.io/agents/), or
[try Stream for free](https://getstream.io/try-for-free/).
