import SBCoachKit
import UserNotifications

/// Weekly practice reminders: local notifications only, nothing leaves the device.
enum PracticeReminders {
    private static var center: UNUserNotificationCenter { .current() }
    private static let plan = TrainingPlan.weekly

    /// Asks for permission (the first time) and schedules the reminders. Returns false if notifications are not allowed.
    static func enable(minutesAfterMidnight: Int) async -> Bool {
        let granted = (try? await center.requestAuthorization(options: [.alert, .sound])) ?? false
        guard granted else { return false }
        await schedule(minutesAfterMidnight: minutesAfterMidnight)
        return true
    }

    /// Replaces any scheduled reminders with ones at the given time.
    static func schedule(minutesAfterMidnight: Int) async {
        disable()
        for reminder in plan.reminders(minutesAfterMidnight: minutesAfterMidnight) {
            let content = UNMutableNotificationContent()
            content.title = reminder.title.current
            content.body = reminder.body.current
            content.sound = .default
            var when = DateComponents()
            when.weekday = reminder.weekday
            when.hour = reminder.hour
            when.minute = reminder.minute
            let trigger = UNCalendarNotificationTrigger(dateMatching: when, repeats: true)
            try? await center.add(UNNotificationRequest(identifier: reminder.id, content: content, trigger: trigger))
        }
    }

    static func disable() {
        center.removePendingNotificationRequests(withIdentifiers: plan.reminders(minutesAfterMidnight: 0).map(\.id))
    }
}
