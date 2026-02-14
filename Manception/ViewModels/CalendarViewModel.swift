import SwiftUI
import EventKit

@Observable
final class CalendarViewModel {
    var events: [CalendarEvent] = []
    var freeSlots: [FreeSlot] = []
    var selectedDate: Date = Date()
    var isLoadingEvents: Bool = false
    var isLoadingSlots: Bool = false
    var hasCalendarAccess: Bool = false
    var selectedSlot: FreeSlot?

    var eventsForSelectedDate: [CalendarEvent] {
        let calendar = Calendar.current
        return events.filter { calendar.isDate($0.startDate, inSameDayAs: selectedDate) }
    }

    var scheduledPlansForSelectedDate: [PlanSuggestion] {
        // This would be populated from the model context
        return []
    }

    func checkAccess() async {
        let calendarService = CalendarService.shared
        calendarService.checkAuthorizationStatus()
        hasCalendarAccess = calendarService.authorizationStatus == .fullAccess
    }

    func requestAccess() async {
        hasCalendarAccess = await CalendarService.shared.requestAccess()
    }

    func loadEvents() async {
        isLoadingEvents = true
        events = await CalendarService.shared.fetchUpcomingEvents(days: 30)
        isLoadingEvents = false
    }

    func loadFreeSlots(preferredTime: PreferredTime = .evening) async {
        isLoadingSlots = true

        let startDate = Date()
        let endDate = Calendar.current.date(byAdding: .day, value: 14, to: startDate)!

        freeSlots = await CalendarService.shared.findFreeSlots(
            in: startDate...endDate,
            minimumDuration: 7200,
            preferredTime: preferredTime
        )

        isLoadingSlots = false
    }

    var weekDates: [Date] {
        let calendar = Calendar.current
        let startOfWeek = calendar.date(
            from: calendar.dateComponents([.yearForWeekOfYear, .weekOfYear], from: selectedDate)
        )!

        return (0..<7).compactMap {
            calendar.date(byAdding: .day, value: $0, to: startOfWeek)
        }
    }

    func selectDate(_ date: Date) {
        selectedDate = date
    }

    func nextWeek() {
        selectedDate = Calendar.current.date(byAdding: .weekOfYear, value: 1, to: selectedDate)!
    }

    func previousWeek() {
        selectedDate = Calendar.current.date(byAdding: .weekOfYear, value: -1, to: selectedDate)!
    }

    func hasEvents(on date: Date) -> Bool {
        let calendar = Calendar.current
        return events.contains { calendar.isDate($0.startDate, inSameDayAs: date) }
    }

    func hasFreeSlot(on date: Date) -> Bool {
        let calendar = Calendar.current
        return freeSlots.contains { calendar.isDate($0.date, inSameDayAs: date) }
    }
}
