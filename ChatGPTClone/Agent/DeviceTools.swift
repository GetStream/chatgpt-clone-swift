import CoreLocation
import EventKit
import Foundation
import MapKit
import StreamAgentsCore

/// What the agent can ask this phone. Each runs here when the model calls it, and only its
/// answer leaves the phone. They are a subset of the `device` group in the agent's
/// `agent.yaml`: the router refuses a session that declares any other tool.
///
/// Adapted from the `swift_assistant` sample's `DeviceTools.swift`.
enum DeviceTools {
    static let all = [localContext, location, events]

    /// The date, time and timezone, which a model in a data centre cannot know. It shares
    /// nothing personal, so it runs without asking, with the client executor and a title so
    /// its step shows on the reply.
    private static let localContext = AgentTool(
        name: "get_local_context",
        description: "The person's current date, local time, timezone and language. Call it "
            + "before answering anything that depends on today or the time.",
        parameters: .strings([:]),
        executor: .client,
        displayTitle: "Checking the time"
    ) { _ in
        let now = Date()
        let zone = TimeZone.current
        let day = now.formatted(.dateTime.weekday(.wide).day().month(.wide).year())
        let time = now.formatted(.dateTime.hour().minute())
        return "It is \(day), \(time) in \(zone.identifier) (\(zone.abbreviation() ?? "")). "
            + "Today as a date is \(now.formatted(isoDay)). "
            + "Their language is \(Locale.current.identifier)."
    }

    /// Where the person is, to the street. It asks first: the reply shows the SDK's approval
    /// card, so it keeps the default executor.
    private static let location = AgentTool(
        name: "get_location",
        description: "Where the person is: their street, neighbourhood and city. Only call it "
            + "when the answer depends on where they are, such as the weather or places nearby.",
        parameters: .strings(
            ["reason": "why you need it, in a few words they would recognise"],
            required: ["reason"]),
        displayTitle: "Checking where you are",
        approval: .init(
            title: "Share your location?",
            message: "The assistant gets your street and city, once.",
            reasonArgument: "reason",
            allowTitle: "Share",
            declineTitle: "Not now")
    ) { _ in
        let here = try await Locator.current()
        let address = try await Locator.address(of: here)
        guard let address else {
            return "They are at latitude \(here.coordinate.latitude), longitude "
                + "\(here.coordinate.longitude), which has no address."
        }
        return "They are at \(address)."
    }

    /// What is on the calendar for one day. The system asks for calendar access itself.
    private static let events = AgentTool(
        name: "list_events",
        description: "The events on the person's calendar for one day.",
        parameters: .strings(["day": "the day as YYYY-MM-DD, in their timezone"], required: ["day"]),
        executor: .client,
        displayTitle: "Checking your calendar"
    ) { arguments in
        guard let start = try? isoDay.parse(arguments["day"]?.stringValue ?? "") else {
            throw ToolFailure("The day has to be a date like 2026-10-16.")
        }
        let store = EKEventStore()
        guard try await store.requestFullAccessToEvents() else {
            throw ToolFailure("They have not allowed calendar access. It is in Settings.")
        }
        let end = Calendar.current.date(byAdding: .day, value: 1, to: start) ?? start
        let found = store.events(matching: store.predicateForEvents(withStart: start, end: end, calendars: nil))
        guard !found.isEmpty else { return "Nothing is on their calendar that day." }
        return found.map { event in
            let when = event.isAllDay
                ? "All day"
                : "\(event.startDate.formatted(date: .omitted, time: .shortened))–"
                    + event.endDate.formatted(date: .omitted, time: .shortened)
            let place = event.location.map { " at \($0)" } ?? ""
            return "\(when): \(event.title ?? "Busy")\(place)"
        }.joined(separator: "\n")
    }

    /// A day as YYYY-MM-DD, in the person's timezone.
    private nonisolated static let isoDay = Date.ISO8601FormatStyle(timeZone: .current).year().month().day()
}

/// Why a tool could not answer, in words the model passes on.
struct ToolFailure: LocalizedError {
    let errorDescription: String?

    init(_ message: String) {
        errorDescription = message
    }
}

/// One reading of where the phone is, with a deadline: Core Location may give nothing, and the
/// router gives a call 30 seconds.
@MainActor
private enum Locator {
    private static let manager = CLLocationManager()

    static func current() async throws -> CLLocation {
        if manager.authorizationStatus == .notDetermined {
            manager.requestWhenInUseAuthorization()
        }
        if [.denied, .restricted].contains(manager.authorizationStatus) {
            throw ToolFailure("They have not allowed location access. It is in Settings.")
        }
        if let recent = manager.location, recent.timestamp.timeIntervalSinceNow > -60 {
            return recent
        }
        let found = try await withThrowingTaskGroup(of: CLLocation?.self) { group in
            group.addTask { try await nextFix() }
            group.addTask {
                try await Task.sleep(for: .seconds(10))
                return nil
            }
            defer { group.cancelAll() }
            return try await group.next() ?? nil
        }
        if let found { return found }
        throw ToolFailure("The phone could not tell where it is just now.")
    }

    /// The street and city of `location`, from MapKit's reverse geocoding.
    static func address(of location: CLLocation) async throws -> String? {
        guard let request = MKReverseGeocodingRequest(location: location) else { return nil }
        let item = try await request.mapItems.first
        return item?.address?.shortAddress ?? item?.address?.fullAddress
    }

    private nonisolated static func nextFix() async throws -> CLLocation? {
        for try await update in CLLocationUpdate.liveUpdates() {
            if let location = update.location { return location }
        }
        return nil
    }
}
