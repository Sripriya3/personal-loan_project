import Foundation
import UserNotifications

protocol NotificationServicing {
    func requestAuthorization() async -> Bool
    func authorizationStatus() async -> UNAuthorizationStatus
    func scheduleReminders(for record: IOURecord, enabled: Bool) async
    func cancelReminders(for recordId: UUID)
    func rescheduleAll(records: [IOURecord], enabled: Bool) async
    func cancelAllReminders()
}

/// Manages local due-date, due-today, and overdue notifications via UserNotifications.
final class NotificationService: NotificationServicing {
    private let center: UNUserNotificationCenter

    init(center: UNUserNotificationCenter = .current()) {
        self.center = center
    }

    func requestAuthorization() async -> Bool {
        do {
            return try await center.requestAuthorization(options: [.alert, .badge, .sound])
        } catch {
            return false
        }
    }

    func authorizationStatus() async -> UNAuthorizationStatus {
        let settings = await center.notificationSettings()
        return settings.authorizationStatus
    }

    func scheduleReminders(for record: IOURecord, enabled: Bool) async {
        cancelReminders(for: record.id)

        guard enabled, record.settlementStatus != .settled else {
            return
        }

        let status = await authorizationStatus()
        guard status == .authorized || status == .provisional else {
            return
        }

        let calendar = Calendar.current
        let now = Date()
        let dueDayStart = calendar.startOfDay(for: record.dueDate)
        let formattedOutstanding = record.outstandingAmount.formattedCurrency()

        // 1. Upcoming reminder: 1 day before due date at 9:00 AM
        if let dayBefore = calendar.date(byAdding: .day, value: -1, to: dueDayStart),
           let upcomingTriggerDate = calendar.date(bySettingHour: 9, minute: 0, second: 0, of: dayBefore),
           upcomingTriggerDate > now {
            await addNotification(
                identifier: identifier(for: record.id, kind: "upcoming"),
                title: "Upcoming IOU Due Tomorrow",
                body: "\(record.personName) (\(record.transactionType.displayName)): \(formattedOutstanding) is due tomorrow.",
                triggerDate: upcomingTriggerDate
            )
        }

        // 2. Due today reminder: on due date at 9:00 AM
        if let dueTodayDate = calendar.date(bySettingHour: 9, minute: 0, second: 0, of: dueDayStart),
           dueTodayDate > now {
            await addNotification(
                identifier: identifier(for: record.id, kind: "duetoday"),
                title: "IOU Due Today",
                body: "\(record.personName) (\(record.transactionType.displayName)): \(formattedOutstanding) is due today.",
                triggerDate: dueTodayDate
            )
        }

        // 3. Overdue reminder: 1 day after due date at 10:00 AM
        if let dayAfter = calendar.date(byAdding: .day, value: 1, to: dueDayStart),
           let overdueDate = calendar.date(bySettingHour: 10, minute: 0, second: 0, of: dayAfter),
           overdueDate > now {
            await addNotification(
                identifier: identifier(for: record.id, kind: "overdue"),
                title: "Overdue IOU Reminder",
                body: "\(record.personName) (\(record.transactionType.displayName)): \(formattedOutstanding) is now overdue.",
                triggerDate: overdueDate
            )
        }
    }

    func cancelReminders(for recordId: UUID) {
        let ids = [
            identifier(for: recordId, kind: "upcoming"),
            identifier(for: recordId, kind: "duetoday"),
            identifier(for: recordId, kind: "overdue")
        ]
        center.removePendingNotificationRequests(withIdentifiers: ids)
        center.removeDeliveredNotifications(withIdentifiers: ids)
    }

    func rescheduleAll(records: [IOURecord], enabled: Bool) async {
        cancelAllReminders()
        guard enabled else { return }
        for record in records where record.settlementStatus != .settled {
            await scheduleReminders(for: record, enabled: true)
        }
    }

    func cancelAllReminders() {
        center.removeAllPendingNotificationRequests()
        center.removeAllDeliveredNotifications()
    }

    private func addNotification(
        identifier: String,
        title: String,
        body: String,
        triggerDate: Date
    ) async {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default

        let components = Calendar.current.dateComponents(
            [.year, .month, .day, .hour, .minute, .second],
            from: triggerDate
        )
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
        let request = UNNotificationRequest(identifier: identifier, content: content, trigger: trigger)

        try? await center.add(request)
    }

    private func identifier(for recordId: UUID, kind: String) -> String {
        "iou-\(recordId.uuidString)-\(kind)"
    }
}
