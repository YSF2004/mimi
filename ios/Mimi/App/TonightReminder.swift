import Foundation
import UserNotifications
import MimiCore

/// The one daily nudge, at 5pm. Each day's reminder names that day's actual pick ("Thursday dinner:
/// black bean tacos"), so it reads like a menu, not an app asking for attention. A week is
/// scheduled ahead and refreshed whenever the app opens, so the names stay right as goals,
/// foods to skip and prices change. Still one a day, never more.
enum TonightReminder {
    /// The old single repeating reminder, replaced by the named ones.
    static let legacyIdentifier = "mimi.tonight-swap"
    static let prefix = "mimi.dinner."
    static let hour = 17

    /// Asks for permission and schedules the week. Returns false if declined.
    @discardableResult
    static func enable(pairs: [SwapPair], firstDay: Date) async -> Bool {
        let center = UNUserNotificationCenter.current()
        guard (try? await center.requestAuthorization(options: [.alert, .sound])) == true else { return false }
        await schedule(pairs: pairs, firstDay: firstDay)
        return true
    }

    /// Re-names the coming week's reminders, but only if the person turned them on.
    static func refreshIfOn(pairs: [SwapPair], firstDay: Date) async {
        let center = UNUserNotificationCenter.current()
        let pending = await center.pendingNotificationRequests()
        let isOn = pending.contains { $0.identifier == legacyIdentifier || $0.identifier.hasPrefix(prefix) }
        guard isOn, await center.notificationSettings().authorizationStatus == .authorized else { return }
        await schedule(pairs: pairs, firstDay: firstDay)
    }

    private static func schedule(pairs: [SwapPair], firstDay: Date) async {
        let center = UNUserNotificationCenter.current()
        let pending = await center.pendingNotificationRequests()
        center.removePendingNotificationRequests(withIdentifiers: pending.map(\.identifier).filter {
            $0 == legacyIdentifier || $0.hasPrefix(prefix)
        })

        let calendar = Calendar.current
        let now = Date.now
        let today = calendar.startOfDay(for: now)
        for offset in 0..<7 {
            guard let day = calendar.date(byAdding: .day, value: offset, to: today),
                  let fire = calendar.date(bySettingHour: hour, minute: 0, second: 0, of: day),
                  fire > now else { continue }
            let words = dinnerReminder(on: day, pair: tonightsPair(pairs, on: day, from: firstDay, calendar: calendar), calendar: calendar)
            let content = UNMutableNotificationContent()
            content.title = words.title
            content.body = words.body
            content.sound = .default
            let when = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: fire)
            let id = prefix + fire.formatted(.iso8601.year().month().day())
            try? await center.add(UNNotificationRequest(
                identifier: id,
                content: content,
                trigger: UNCalendarNotificationTrigger(dateMatching: when, repeats: false)
            ))
        }
    }
}
