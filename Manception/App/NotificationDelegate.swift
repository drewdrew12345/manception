import Foundation
import UserNotifications
import UIKit

final class NotificationDelegate: NSObject, UNUserNotificationCenterDelegate {

    // Handle notification when app is in foreground
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        // Show notification even when app is in foreground
        completionHandler([.banner, .badge, .sound])
    }

    // Handle notification tap
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        let userInfo = response.notification.request.content.userInfo

        if let type = userInfo["type"] as? String {
            switch type {
            case "new_idea":
                // Navigate to ideas tab
                NotificationCenter.default.post(
                    name: .navigateToTab,
                    object: nil,
                    userInfo: ["tab": "ideas"]
                )

            case "plan_suggestion":
                // Navigate to planner tab
                NotificationCenter.default.post(
                    name: .navigateToTab,
                    object: nil,
                    userInfo: ["tab": "planner"]
                )

            case "date_reminder":
                // Navigate to planner tab
                NotificationCenter.default.post(
                    name: .navigateToTab,
                    object: nil,
                    userInfo: ["tab": "planner"]
                )

            case "weekly_reminder":
                // Navigate to ideas tab
                NotificationCenter.default.post(
                    name: .navigateToTab,
                    object: nil,
                    userInfo: ["tab": "ideas"]
                )

            default:
                break
            }
        }

        completionHandler()
    }
}

// MARK: - Navigation Notification

extension Notification.Name {
    static let navigateToTab = Notification.Name("navigateToTab")
}

// MARK: - App Delegate for Remote Notifications

final class AppDelegate: NSObject, UIApplicationDelegate {
    let notificationDelegate = NotificationDelegate()

    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        // Set notification delegate
        UNUserNotificationCenter.current().delegate = notificationDelegate

        // Register for remote notifications (for CloudKit push)
        application.registerForRemoteNotifications()

        return true
    }

    func application(
        _ application: UIApplication,
        didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data
    ) {
        // CloudKit handles this automatically
    }

    func application(
        _ application: UIApplication,
        didFailToRegisterForRemoteNotificationsWithError error: Error
    ) {
        print("Failed to register for remote notifications: \(error.localizedDescription)")
    }

    func application(
        _ application: UIApplication,
        didReceiveRemoteNotification userInfo: [AnyHashable: Any],
        fetchCompletionHandler completionHandler: @escaping (UIBackgroundFetchResult) -> Void
    ) {
        // Handle CloudKit notifications for partner sync
        if let _ = userInfo["ck"] as? [String: Any] {
            // Trigger a sync of partner ideas
            NotificationCenter.default.post(
                name: .partnerDataUpdated,
                object: nil
            )
            completionHandler(.newData)
        } else {
            completionHandler(.noData)
        }
    }
}

extension Notification.Name {
    static let partnerDataUpdated = Notification.Name("partnerDataUpdated")
}
