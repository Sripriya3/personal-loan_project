import Foundation

/// Aggregated report produced by monitoring all due dates against the current calendar day.
struct DueMonitoringReport: Equatable {
    let upcomingPayments: [IOURecord]
    let dueTodayPayments: [IOURecord]
    let overduePayments: [IOURecord]
    let totalOverdueAmount: Decimal
    let settledCount: Int

    var activeDueListChronological: [IOURecord] {
        (dueTodayPayments + upcomingPayments)
            .sorted { $0.dueDate < $1.dueDate }
    }
}

/// Evaluates payment statuses, overdue day counts, and triggers overdue notifications when needed.
enum DueDateMonitoringService {
    static func evaluate(
        records: [IOURecord],
        referenceDate: Date = Date(),
        calendar: Calendar = .current
    ) -> DueMonitoringReport {
        var upcoming: [IOURecord] = []
        var dueToday: [IOURecord] = []
        var overdue: [IOURecord] = []
        var overdueAmount: Decimal = .zero
        var settled = 0

        for record in records {
            let status = record.paymentStatus(relativeTo: referenceDate, calendar: calendar)
            switch status {
            case .paid:
                settled += 1
            case .overdue:
                overdue.append(record)
                overdueAmount += record.outstandingAmount
            case .dueToday:
                dueToday.append(record)
            case .upcoming, .partiallyPaid:
                upcoming.append(record)
            }
        }

        upcoming.sort { $0.dueDate < $1.dueDate }
        dueToday.sort { $0.outstandingAmount > $1.outstandingAmount }
        overdue.sort {
            let daysL = $0.overdueDays(relativeTo: referenceDate, calendar: calendar)
            let daysR = $1.overdueDays(relativeTo: referenceDate, calendar: calendar)
            if daysL != daysR { return daysL > daysR }
            return $0.outstandingAmount > $1.outstandingAmount
        }

        return DueMonitoringReport(
            upcomingPayments: upcoming,
            dueTodayPayments: dueToday,
            overduePayments: overdue,
            totalOverdueAmount: overdueAmount.roundedCurrency,
            settledCount: settled
        )
    }

    static func syncDueNotifications(
        records: [IOURecord],
        notificationService: NotificationServicing,
        notificationsEnabled: Bool,
        referenceDate: Date = Date()
    ) async {
        await notificationService.rescheduleAll(records: records, enabled: notificationsEnabled)
        if notificationsEnabled {
            let report = evaluate(records: records, referenceDate: referenceDate)
            for overdueRecord in report.overduePayments {
                await notificationService.scheduleImmediateOverdueAlertIfNeeded(
                    for: overdueRecord,
                    referenceDate: referenceDate
                )
            }
        }
    }
}
