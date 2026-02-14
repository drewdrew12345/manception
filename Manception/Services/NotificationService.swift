import Foundation
import UserNotifications

@MainActor
final class NotificationService: ObservableObject {
    static let shared = NotificationService()

    @Published var isAuthorized = false

    private let center = UNUserNotificationCenter.current()

    init() {
        Task {
            await checkAuthorizationStatus()
        }
    }

    func checkAuthorizationStatus() async {
        let settings = await center.notificationSettings()
        isAuthorized = settings.authorizationStatus == .authorized
    }

    func requestAuthorization() async -> Bool {
        do {
            let granted = try await center.requestAuthorization(options: [.alert, .badge, .sound])
            isAuthorized = granted
            return granted
        } catch {
            isAuthorized = false
            return false
        }
    }

    // MARK: - Schedule Notifications

    func scheduleNewIdeaNotification(ideaTitle: String, fromPartner: String) {
        let content = UNMutableNotificationContent()
        content.title = "New Date Idea!"
        content.body = "\(fromPartner) shared a new idea: \"\(ideaTitle)\""
        content.sound = .default
        content.categoryIdentifier = "NEW_IDEA"
        content.userInfo = ["type": "new_idea", "title": ideaTitle]

        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 1, repeats: false)
        let request = UNNotificationRequest(
            identifier: "idea-\(UUID().uuidString)",
            content: content,
            trigger: trigger
        )

        center.add(request)
    }

    func schedulePlanSuggestionNotification(planTitle: String) {
        let content = UNMutableNotificationContent()
        content.title = "AI Plan Ready!"
        content.body = "Check out this date plan: \"\(planTitle)\""
        content.sound = .default
        content.categoryIdentifier = "PLAN_SUGGESTION"
        content.userInfo = ["type": "plan_suggestion", "title": planTitle]

        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 1, repeats: false)
        let request = UNNotificationRequest(
            identifier: "plan-\(UUID().uuidString)",
            content: content,
            trigger: trigger
        )

        center.add(request)
    }

    func scheduleDateReminder(planTitle: String, date: Date) {
        let content = UNMutableNotificationContent()
        content.title = "Date Night Tomorrow!"
        content.body = "Don't forget: \"\(planTitle)\" is tomorrow. Time to prep!"
        content.sound = .default
        content.categoryIdentifier = "DATE_REMINDER"
        content.userInfo = ["type": "date_reminder", "title": planTitle]

        // Schedule for the day before at 10am
        let calendar = Calendar.current
        guard let reminderDate = calendar.date(byAdding: .day, value: -1, to: date) else { return }
        var dateComponents = calendar.dateComponents([.year, .month, .day], from: reminderDate)
        dateComponents.hour = 10
        dateComponents.minute = 0

        let trigger = UNCalendarNotificationTrigger(dateMatching: dateComponents, repeats: false)
        let request = UNNotificationRequest(
            identifier: "reminder-\(UUID().uuidString)",
            content: content,
            trigger: trigger
        )

        center.add(request)
    }

    func scheduleWeeklyPlanningReminder(dayOfWeek: Int = 5, hour: Int = 18) {
        let content = UNMutableNotificationContent()
        content.title = "Weekend Planning Time"
        content.body = "Any date ideas for this weekend? Check what your partner has suggested!"
        content.sound = .default
        content.categoryIdentifier = "WEEKLY_REMINDER"
        content.userInfo = ["type": "weekly_reminder"]

        var dateComponents = DateComponents()
        dateComponents.weekday = dayOfWeek  // Friday
        dateComponents.hour = hour

        let trigger = UNCalendarNotificationTrigger(dateMatching: dateComponents, repeats: true)
        let request = UNNotificationRequest(
            identifier: "weekly-planning",
            content: content,
            trigger: trigger
        )

        center.add(request)
    }

    func scheduleInspirationNotification() {
        let inspirations = [
            "When was the last time you surprised your partner? Drop a new idea in Manception!",
            "Relationship tip: The best dates come from paying attention to the little things your partner mentions.",
            "Have 5 minutes? Browse your partner's ideas and turn one into a plan!",
            "Fun fact: Couples who plan dates together report higher relationship satisfaction.",
            "It's been a while since your last date plan. Your partner might love a surprise outing!"
        ]

        let content = UNMutableNotificationContent()
        content.title = "Date Inspiration"
        content.body = inspirations.randomElement()!
        content.sound = .default
        content.categoryIdentifier = "INSPIRATION"

        // Random time in the next 3 days
        let randomHours = Int.random(in: 24...72)
        let trigger = UNTimeIntervalNotificationTrigger(
            timeInterval: TimeInterval(randomHours * 3600),
            repeats: false
        )

        let request = UNNotificationRequest(
            identifier: "inspiration-\(UUID().uuidString)",
            content: content,
            trigger: trigger
        )

        center.add(request)
    }

    // MARK: - Notification Categories

    func registerNotificationCategories() {
        let viewAction = UNNotificationAction(
            identifier: "VIEW_ACTION",
            title: "View",
            options: .foreground
        )

        let laterAction = UNNotificationAction(
            identifier: "LATER_ACTION",
            title: "Later",
            options: []
        )

        let ideaCategory = UNNotificationCategory(
            identifier: "NEW_IDEA",
            actions: [viewAction, laterAction],
            intentIdentifiers: []
        )

        let planCategory = UNNotificationCategory(
            identifier: "PLAN_SUGGESTION",
            actions: [viewAction, laterAction],
            intentIdentifiers: []
        )

        let reminderCategory = UNNotificationCategory(
            identifier: "DATE_REMINDER",
            actions: [viewAction],
            intentIdentifiers: []
        )

        center.setNotificationCategories([ideaCategory, planCategory, reminderCategory])
    }

    // MARK: - Clear Notifications

    func clearAllNotifications() {
        center.removeAllPendingNotificationRequests()
        center.removeAllDeliveredNotifications()
    }

    func clearNotification(identifier: String) {
        center.removePendingNotificationRequests(withIdentifiers: [identifier])
        center.removeDeliveredNotifications(withIdentifiers: [identifier])
    }
}
