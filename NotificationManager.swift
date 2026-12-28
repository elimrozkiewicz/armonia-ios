import Foundation
import UserNotifications

enum NotificationManager {
    static func requestPermission() async -> Bool {
        do {
            return try await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .badge, .sound])
        } catch {
            return false
        }
    }

    static func scheduleReminder(
        id: String,
        title: String,
        body: String,
        hour: Int,
        minute: Int,
        silentMode: Bool,
        dndEnabled: Bool,
        dndStartHour: Int = 22,
        dndEndHour: Int = 7
    ) {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [id])

        guard !silentMode else { return }

        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body

        let isInDnd = isHour(hour, insideDndFrom: dndStartHour, to: dndEndHour)
        content.sound = (dndEnabled && isInDnd) ? nil : .default

        var components = DateComponents()
        components.hour = hour
        components.minute = minute

        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: true)
        let request = UNNotificationRequest(identifier: id, content: content, trigger: trigger)
        center.add(request)
    }

    static func disableAllNotifications() {
        UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
    }

    private static func isHour(_ hour: Int, insideDndFrom start: Int, to end: Int) -> Bool {
        if start == end { return false }
        if start < end {
            return (start..<end).contains(hour)
        } else {
            return hour >= start || hour < end
        }
    }
}
