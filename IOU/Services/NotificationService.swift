import Foundation
import UserNotifications

protocol NotificationServicing {
    func requestAuthorization() async -> Bool
    func authorizationStatus() async -> UNAuthorizationStatus
    func scheduleReminders(for record: IOURecord, enabled: Bool) async
    func scheduleImmediateOverdueAlertIfNeeded(for record: IOURecord, referenceDate: Date) async
    func cancelReminders(for recordId: UUID)
    func rescheduleAll(records: [IOURecord], enabled: Bool) async
    func cancelAllReminders()
}

/// Manages local due-date notifications (3 days before, 1 day before, due today, and overdue).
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

        // 1. 3 days before due date at 9:00 AM
        if let threeDaysBefore = calendar.date(byAdding: .day, value: -3, to: dueDayStart),
           let triggerDate = calendar.date(bySettingHour: 9, minute: 0, second: 0, of: threeDaysBefore),
           triggerDate > now {
            await addNotification(
                identifier: identifier(for: record.id, kind: "3daysbefore"),
                title: "Upcoming Payment in 3 Days",
                body: "\(record.personName) (\(record.transactionType.displayName)): \(formattedOutstanding) is due on \(record.dueDate.formattedMedium).",
                triggerDate: triggerDate
            )
        }

        // 2. 1 day before due date at 9:00 AM
        if let dayBefore = calendar.date(byAdding: .day, value: -1, to: dueDayStart),
           let upcomingTriggerDate = calendar.date(bySettingHour: 9, minute: 0, second: 0, of: dayBefore),
           upcomingTriggerDate > now {
            await addNotification(
                identifier: identifier(for: record.id, kind: "upcoming"),
                title: "Payment Due Tomorrow",
                body: "\(record.personName) (\(record.transactionType.displayName)): \(formattedOutstanding) is due tomorrow.",
                triggerDate: upcomingTriggerDate
            )
        }

        // 3. On the due date at 9:00 AM
        if let dueTodayDate = calendar.date(bySettingHour: 9, minute: 0, second: 0, of: dueDayStart),
           dueTodayDate > now {
            await addNotification(
                identifier: identifier(for: record.id, kind: "duetoday"),
                title: "Payment Due Today",
                body: "\(record.personName) (\(record.transactionType.displayName)): \(formattedOutstanding) is due today.",
                triggerDate: dueTodayDate
            )
        }

        // 4. After the due date (1 day overdue at 10:00 AM)
        if let dayAfter = calendar.date(byAdding: .day, value: 1, to: dueDayStart),
           let overdueDate = calendar.date(bySettingHour: 10, minute: 0, second: 0, of: dayAfter),
           overdueDate > now {
            await addNotification(
                identifier: identifier(for: record.id, kind: "overdue"),
                title: "Payment Overdue!",
                body: "Payment Overdue! \(record.personName) has an outstanding balance of \(formattedOutstanding) for 1 day.",
                triggerDate: overdueDate
            )
        }
    }

    func scheduleImmediateOverdueAlertIfNeeded(for record: IOURecord, referenceDate: Date = Date()) async {
        guard record.isOverdue(relativeTo: referenceDate), record.outstandingAmount > .zero else {
            return
        }

        let status = await authorizationStatus()
        guard status == .authorized || status == .provisional else {
            return
        }

        let days = max(1, record.overdueDays(relativeTo: referenceDate))
        let dayLabel = days == 1 ? "day" : "days"
        let amountStr = record.outstandingAmount.formattedCurrency()

        let content = UNMutableNotificationContent()
        content.title = "Payment Overdue!"
        content.body = "Payment Overdue! \(record.personName) has an outstanding balance of \(amountStr) for \(days) \(dayLabel)."
        content.sound = .default

        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 2, repeats: false)
        let request = UNNotificationRequest(
            identifier: identifier(for: record.id, kind: "overdue-live-\(days)"),
            content: content,
            trigger: trigger
        )
        try? await center.add(request)
    }

    func cancelReminders(for recordId: UUID) {
        let ids = [
            identifier(for: recordId, kind: "3daysbefore"),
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

    /// Generates an explicit user-initiated reminder message for sharing via iOS Share Sheet.
    static func shareableReminderText(for record: IOURecord, referenceDate: Date = Date()) -> String {
        let amount = record.outstandingAmount.formattedCurrency()
        if record.isOverdue(relativeTo: referenceDate) {
            let days = record.overdueDays(relativeTo: referenceDate)
            let dayText = days == 1 ? "day" : "days"
            return "Hi \(record.personName), friendly reminder regarding our \(record.transactionType.displayName) IOU: \(amount) is overdue by \(days) \(dayText) (due \(record.dueDate.formattedMedium))."
        }
        return "Hi \(record.personName), friendly reminder regarding our \(record.transactionType.displayName) IOU of \(amount), due on \(record.dueDate.formattedMedium)."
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
