import Foundation
import UserNotifications

/// The one daily nudge: a local notification at 5pm, "Tonight's swap is ready".
enum TonightReminder {
    static let identifier = "mimi.tonight-swap"

    /// Asks for permission and schedules the repeating reminder. Returns false if declined.
    @discardableResult
    static func enable(hour: Int = 17) async -> Bool {
        let center = UNUserNotificationCenter.current()
        guard (try? await center.requestAuthorization(options: [.alert, .sound])) == true else { return false }

        let content = UNMutableNotificationContent()
        content.title = "Tonight’s swap is ready"
        content.body = "See what it is and how much it saves."
        content.sound = .default

        var time = DateComponents()
        time.hour = hour
        time.minute = 0
        let request = UNNotificationRequest(
            identifier: identifier,
            content: content,
            trigger: UNCalendarNotificationTrigger(dateMatching: time, repeats: true)
        )
        do {
            try await center.add(request)
            return true
        } catch {
            return false
        }
    }
}
