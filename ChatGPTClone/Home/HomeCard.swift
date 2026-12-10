import Foundation

/// A suggestion on the home screen. Tapping its button asks the agent `prompt`.
struct HomeCard: Identifiable, Equatable {
    let id: String
    let emoji: String
    let title: String
    /// The body, with `highlight` underlined with dots where it appears.
    let body: String
    let highlight: String
    let actionTitle: String
    let prompt: String

    /// What the agent behind this app can do on its own: the phone's calendar, time and place,
    /// and the person's Linear and Gmail once connected.
    static let all: [HomeCard] = [
        HomeCard(
            id: "day",
            emoji: "📅",
            title: "Plan for what's ahead of you today",
            body: "Your calendar is right here on the phone. I can go through today's events and flag anything that needs prep before it starts, from back-to-back meetings and the time to get between them to who you're meeting and what to read first. Spend less time checking the schedule and more time ready for it.",
            highlight: "today's events",
            actionTitle: "Review my day",
            prompt: "What's on my calendar today? Flag anything I should prepare for."
        ),
        HomeCard(
            id: "weather",
            emoji: "🌤️",
            title: "Dress for the weather wherever you're headed",
            body: "Heading out later? I can check where you are and tell you what to expect for the rest of the day, hour by hour, and whether you'll want a jacket.",
            highlight: "where you are",
            actionTitle: "Check the weather",
            prompt: "What's the weather like where I am for the rest of today?"
        ),
        HomeCard(
            id: "tickets",
            emoji: "🎯",
            title: "Your most important tickets in Linear this week",
            body: "Connect Linear and I'll sort what's assigned to you by priority, due date and what changed last, so you know where to start. I'll also point out anything blocked or waiting on your review.",
            highlight: "Connect Linear",
            actionTitle: "Show my tickets",
            prompt: "What are my most important Linear tickets?"
        ),
        HomeCard(
            id: "inbox",
            emoji: "📬",
            title: "Catch up on the emails waiting on you",
            body: "I can skim your Gmail for the threads that are waiting on you and draft replies for you to look over before anything is sent. Newsletters and notifications stay out of the way.",
            highlight: "waiting on you",
            actionTitle: "Summarize my inbox",
            prompt: "Which emails in my Gmail are waiting on a reply from me? Summarize them."
        ),
    ]
}
