import Foundation
import EventKit

@MainActor
final class CalendarService: ObservableObject {
    static let shared = CalendarService()

    private let eventStore = EKEventStore()
    @Published var authorizationStatus: EKAuthorizationStatus = .notDetermined
    @Published var upcomingEvents: [CalendarEvent] = []

    init() {
        checkAuthorizationStatus()
    }

    func checkAuthorizationStatus() {
        authorizationStatus = EKEventStore.authorizationStatus(for: .event)
    }

    func requestAccess() async -> Bool {
        do {
            let granted = try await eventStore.requestFullAccessToEvents()
            authorizationStatus = granted ? .fullAccess : .denied
            return granted
        } catch {
            authorizationStatus = .denied
            return false
        }
    }

    // MARK: - Fetch Events

    func fetchUpcomingEvents(days: Int = 14) async -> [CalendarEvent] {
        guard authorizationStatus == .fullAccess else { return [] }

        let calendars = eventStore.calendars(for: .event)
        let startDate = Date()
        let endDate = Calendar.current.date(byAdding: .day, value: days, to: startDate)!

        let predicate = eventStore.predicateForEvents(
            withStart: startDate,
            end: endDate,
            calendars: calendars
        )

        let ekEvents = eventStore.events(matching: predicate)

        let events = ekEvents.map { event in
            CalendarEvent(
                id: event.eventIdentifier,
                title: event.title ?? "Untitled",
                startDate: event.startDate,
                endDate: event.endDate,
                isAllDay: event.isAllDay,
                location: event.location,
                calendarName: event.calendar.title,
                calendarColor: event.calendar.cgColor
            )
        }

        upcomingEvents = events
        return events
    }

    // MARK: - Find Free Slots

    func findFreeSlots(
        in dateRange: ClosedRange<Date>,
        minimumDuration: TimeInterval = 7200,
        preferredTime: PreferredTime = .evening
    ) async -> [FreeSlot] {
        let events = await fetchUpcomingEvents(days: 14)
        var freeSlots: [FreeSlot] = []

        let calendar = Calendar.current
        var currentDate = dateRange.lowerBound

        while currentDate <= dateRange.upperBound {
            let dayEvents = events.filter { calendar.isDate($0.startDate, inSameDayAs: currentDate) }

            let slotRanges = preferredTimeRanges(for: preferredTime, on: currentDate)

            for slotRange in slotRanges {
                let hasConflict = dayEvents.contains { event in
                    event.startDate < slotRange.upperBound && event.endDate > slotRange.lowerBound
                }

                if !hasConflict {
                    let duration = slotRange.upperBound.timeIntervalSince(slotRange.lowerBound)
                    if duration >= minimumDuration {
                        freeSlots.append(FreeSlot(
                            date: currentDate,
                            startTime: slotRange.lowerBound,
                            endTime: slotRange.upperBound,
                            duration: duration
                        ))
                    }
                }
            }

            currentDate = calendar.date(byAdding: .day, value: 1, to: currentDate)!
        }

        return freeSlots
    }

    // MARK: - Create Event

    func createDateEvent(
        title: String,
        startDate: Date,
        endDate: Date,
        location: String?,
        notes: String?
    ) async throws -> String {
        guard authorizationStatus == .fullAccess else {
            throw CalendarError.notAuthorized
        }

        let event = EKEvent(eventStore: eventStore)
        event.title = title
        event.startDate = startDate
        event.endDate = endDate
        event.location = location
        event.notes = notes
        event.calendar = eventStore.defaultCalendarForNewEvents

        // Add a reminder 1 hour before
        let alarm = EKAlarm(relativeOffset: -3600)
        event.addAlarm(alarm)

        // Add a second reminder 1 day before
        let dayBeforeAlarm = EKAlarm(relativeOffset: -86400)
        event.addAlarm(dayBeforeAlarm)

        try eventStore.save(event, span: .thisEvent)
        return event.eventIdentifier
    }

    // MARK: - Delete Event

    func deleteEvent(identifier: String) throws {
        guard let event = eventStore.event(withIdentifier: identifier) else {
            throw CalendarError.eventNotFound
        }
        try eventStore.remove(event, span: .thisEvent)
    }

    // MARK: - Helpers

    private func preferredTimeRanges(for time: PreferredTime, on date: Date) -> [ClosedRange<Date>] {
        let calendar = Calendar.current

        func makeRange(startHour: Int, endHour: Int) -> ClosedRange<Date> {
            let start = calendar.date(bySettingHour: startHour, minute: 0, second: 0, of: date)!
            let end = calendar.date(bySettingHour: endHour, minute: 0, second: 0, of: date)!
            return start...end
        }

        switch time {
        case .morning:
            return [makeRange(startHour: 8, endHour: 12)]
        case .afternoon:
            return [makeRange(startHour: 12, endHour: 17)]
        case .evening:
            return [makeRange(startHour: 17, endHour: 22)]
        case .lateNight:
            return [makeRange(startHour: 21, endHour: 23)]
        case .weekend:
            let weekday = calendar.component(.weekday, from: date)
            if weekday == 1 || weekday == 7 {
                return [makeRange(startHour: 10, endHour: 22)]
            }
            return []
        case .anyTime:
            return [makeRange(startHour: 9, endHour: 22)]
        }
    }
}

// MARK: - Models

struct CalendarEvent: Identifiable {
    let id: String
    let title: String
    let startDate: Date
    let endDate: Date
    let isAllDay: Bool
    let location: String?
    let calendarName: String
    let calendarColor: CGColor?
}

struct FreeSlot: Identifiable {
    let id = UUID()
    let date: Date
    let startTime: Date
    let endTime: Date
    let duration: TimeInterval

    var formattedTimeRange: String {
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        return "\(formatter.string(from: startTime)) - \(formatter.string(from: endTime))"
    }

    var formattedDate: String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        return formatter.string(from: date)
    }
}

enum CalendarError: LocalizedError {
    case notAuthorized
    case eventNotFound
    case saveFailed

    var errorDescription: String? {
        switch self {
        case .notAuthorized:
            return "Calendar access is not authorized. Please enable it in Settings."
        case .eventNotFound:
            return "The calendar event could not be found."
        case .saveFailed:
            return "Failed to save the event to your calendar."
        }
    }
}
