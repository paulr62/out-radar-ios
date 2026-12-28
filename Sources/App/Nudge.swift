import BackgroundTasks
import Foundation
import UserNotifications

/// The Thursday evening notification.
enum Nudge {
    static func askPermission() async -> Bool {
        (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])) ?? false
    }

    static func isBlocked() async -> Bool {
        await UNUserNotificationCenter.current().notificationSettings().authorizationStatus == .denied
    }

    static func schedule(on: Bool, weekend: Weekend, pick: Suggestion?, isGoing: Bool) {
        let center = UNUserNotificationCenter.current()
        let ids = (0..<4).map { "thursday-\($0)" }
        center.removePendingNotificationRequests(withIdentifiers: ids)
        guard on else { return }
        var date = Weekend.nextThursday(after: .now)
        for (i, id) in ids.enumerated() {
            let content = UNMutableNotificationContent()
            content.sound = .default
            // Only name a place when this Thursday belongs to the weekend already planned.
            if i == 0, let pick, Weekend.upcoming(from: date).key == weekend.key {
                content.title = isGoing ? "\(pick.place.name) on \(pick.day.title)" : "This weekend: \(pick.place.name)"
                content.body = "\(WeatherWords.summary(pick.forecast)). \(isGoing ? "Tap for the plan." : "\(pick.day.title) looks best.")"
            } else {
                content.title = "Your weekend pick is ready"
                content.body = "Open Day Out Radar to see where the weather suits."
            }
            let parts = Weekend.calendar.dateComponents([.year, .month, .day, .hour, .minute, .timeZone], from: date)
            let trigger = UNCalendarNotificationTrigger(dateMatching: parts, repeats: false)
            center.add(UNNotificationRequest(identifier: id, content: content, trigger: trigger))
            date = Weekend.nextThursday(after: date.addingTimeInterval(60))
        }
    }

    /// iOS decides exactly when this runs. It keeps the forecast in the notification fresh.
    static func requestBackgroundRefresh() {
        let request = BGAppRefreshTaskRequest(identifier: DayOutRadarApp.refreshTask)
        request.earliestBeginDate = .now.addingTimeInterval(6 * 3600)
        try? BGTaskScheduler.shared.submit(request)
    }
}
