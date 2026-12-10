# ChatGPT Clone

A SwiftUI app in the style of ChatGPT's current iOS design, built on Stream Agents' Swift SDK,
[stream-agents-swift](https://github.com/GetStream/stream-agents-swift) (its `StreamAgentsUI` and
`StreamAgentsVoice` products). It talks to the `chatgpt_clone` agent that `agent/` describes, which
runs on xAI's Grok (`xai/grok-4.7`).

- **The conversation is the SDK's.** It uses StreamAgentsUI's `MessageList` and `MessageComposer`:
  streaming Markdown, reasoning, tool steps, approval and sign-in cards, reply actions, errors and
  retry. The composer's input slot is replaced with the reference's glass pill, which turns into a
  card while you write.
- **Voice is the SDK's.** Voice mode and the Dot tab use StreamAgentsVoice's `VoiceView` on the
  conversation's own session.
- **The rest is built in the app.** That covers the home screen with its card deck, the glass "+"
  menu, the top bar, the tabs and the sidebar.

The animations were matched frame by frame against screen recordings of ChatGPT. Tap the stack
of cards to open it, or move it up with a finger: the deck follows the finger the whole way, back
and forth until you let go. The first card grows, and the others slide out from under it, each
tucked a little under the one above until they come apart. Pull the open deck down from its top
to close it the same way.

## Run it

The app talks to Stream's hosted router, which holds the `chatgpt_clone` agent for the Stream
app whose public key is in `ChatGPTClone/Agent/Config.swift`. It signs in as `juno-owner` with a
user token kept there too, so it needs nothing running on your Mac.

1. Generate the project and open it:

   ```bash
   xcodegen generate
   open ChatGPTClone.xcodeproj
   ```

2. Run it on your iPhone (iOS 26 or newer) or a simulator. `project.yml` signs with team
   `EHV7XZLAHA`; change `DEVELOPMENT_TEAM` there for another team.

The token in `Config.streamToken` is good until 2027-03-10. It is that user's credential, so keep
the build to your own phone. To sign a new one, with the Stream app's secret, which never goes in
the app:

```bash
STREAM_API_SECRET=<the app's secret> scripts/sign-token.sh juno-owner 90
```

The agent is the `swift_assistant` sample's, with its own name, Grok as its model, and
instructions that tell it to say it is Grok when asked. To change it, edit `agent/` and
store it again with the sample's `configure`, which takes the folder to read. Leaving out the
router's URL sends it to the hosted router:

```bash
cd ~/workspace/Vision-Agents/examples/voice_agents/swift_assistant
STREAM_API_KEY=<the app's key> STREAM_API_SECRET=<the app's secret> \
  go run ./configure -dir ~/workspace/ChatGPTClone/agent
```

## The side-by-side demo

`RecordedDemoTests` plays the steps of the reference recording on a phone, at their times, and
asks the live agent which model it is. It is skipped unless `TEST_RUNNER_RECORD_DEMO=1` is set,
and it synthesizes the touches with private XCTest classes (`TouchScript`), so it is for making
the demo only. Record the phone's screen while it runs, in a Release build:

```bash
TEST_RUNNER_RECORD_DEMO=1 xcodebuild test -project ChatGPTClone.xcodeproj -scheme ChatGPTClone \
  -configuration Release ENABLE_TESTABILITY=YES -destination 'id=<your iPhone>' \
  -only-testing:ChatGPTCloneUITests/RecordedDemoTests
```

## Without the router

In a Debug build, pass the launch argument `-previewMode`. Each conversation then runs on the
SDK's preview session, which answers with a canned reply, streamed a word at a time. The UI tests
use this mode.

## Tests

The unit tests check the home cards and the Thinking mode. The UI tests walk through the whole
app on the preview session:

- the deck, opened and closed by tapping and by hand, quickly and slowly, and left as it was by a
  short drag;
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

Each UI test prints a `STEP` line with a timestamp as it starts each step, and pauses after it.
This is deliberate: it lets a screen recording of the run be compared with the reference
recording, step by step.
