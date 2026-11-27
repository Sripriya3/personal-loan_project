import XCTest
import UserNotifications
@testable import IOU

private final class MockNotificationService: NotificationServicing {
    var scheduledRecordIDs: [UUID] = []
    var immediateOverdueRecordIDs: [UUID] = []
    var cancelledRecordIDs: [UUID] = []

    func requestAuthorization() async -> Bool { true }
    func authorizationStatus() async -> UNAuthorizationStatus { .authorized }
    func scheduleReminders(for record: IOURecord, enabled: Bool) async {
        if enabled && record.settlementStatus != .settled {
            scheduledRecordIDs.append(record.id)
        } else {
            cancelledRecordIDs.append(record.id)
        }
    }
    func scheduleImmediateOverdueAlertIfNeeded(for record: IOURecord, referenceDate: Date) async {
        immediateOverdueRecordIDs.append(record.id)
    }
    func cancelReminders(for recordId: UUID) {
        cancelledRecordIDs.append(recordId)
    }
    func rescheduleAll(records: [IOURecord], enabled: Bool) async {
        for r in records where r.settlementStatus != .settled && enabled {
            scheduledRecordIDs.append(r.id)
        }
    }
    func cancelAllReminders() {}
}

@MainActor
final class RewardPointsAndDueMonitoringTests: XCTestCase {
    func testRewardAllocationAndDuplicatePreventionAndStreak() throws {
        let persistence = try PersistenceService(inMemory: true)
        let rewardsService = RewardPointsService(persistenceService: persistence)
        let notifications = MockNotificationService()
        let txService = TransactionService(
            persistenceService: persistence,
            rewardPointsService: rewardsService,
            notificationService: notifications
        )

        let calendar = Calendar.current
        let today = Date()
        let nextWeek = calendar.date(byAdding: .day, value: 7, to: today)!

        // Scenario 1 & 2: Partial on-time repayment (+10 +20 = 30 pts)
        let loan1 = try txService.createTransaction(
            personName: "Rahul",
            transactionType: .borrowed,
            amount: 1000,
            transactionDate: today,
            dueDate: nextWeek,
            paymentFrequency: .oneTime,
            category: "Personal",
            description: "Loan 1",
            notes: "",
            notificationsEnabled: true
        )

        let r1 = try txService.recordRepayment(
            to: loan1,
            amount: 400,
            repaymentDate: today,
            notes: "Part 1",
            notificationsEnabled: true
        )
        XCTAssertEqual(r1.awardedRewards.map(\.points).reduce(0, +), 30)

        // Scenario 5: Re-evaluating the same repayment does NOT award duplicate points
        let duplicateAttempt = try rewardsService.processRewards(for: r1.repayment, on: loan1, calendar: calendar)
        XCTAssertTrue(duplicateAttempt.isEmpty)

        // Second on-time partial repayment (+10 +20 = 30 pts)
        let r2 = try txService.recordRepayment(
            to: loan1,
            amount: 300,
            repaymentDate: today,
            notes: "Part 2",
            notificationsEnabled: true
        )
        XCTAssertEqual(r2.awardedRewards.map(\.points).reduce(0, +), 30)

        // Scenario 3 & 4: Third consecutive on-time repayment settles the loan!
        // (+10 repayment +20 on-time +30 full loan paid +25 3-streak = 85 pts)
        let r3 = try txService.recordRepayment(
            to: loan1,
            amount: 300,
            repaymentDate: today,
            notes: "Final",
            notificationsEnabled: true
        )
        XCTAssertEqual(r3.awardedRewards.map(\.points).reduce(0, +), 85)
        XCTAssertEqual(loan1.settlementStatus, .settled)
        XCTAssertEqual(loan1.paymentStatus(relativeTo: today, calendar: calendar), .paid)

        let allRewards = try persistence.fetchAllRewardTransactions()
        let summary = rewardsService.calculateSummary(
            records: [loan1],
            rewards: allRewards,
            referenceDate: today,
            calendar: calendar
        )
        XCTAssertEqual(summary.totalPoints, 145)
        XCTAssertEqual(summary.currentLevel, .responsible)
        XCTAssertEqual(summary.currentOnTimeStreak, 3)
        XCTAssertEqual(summary.onTimeRepaymentPercentage, 100, accuracy: 0.01)
    }

    func testAchievementLevelsThresholds() {
        XCTAssertEqual(AchievementLevel.level(for: 0), .beginner)
        XCTAssertEqual(AchievementLevel.level(for: 99), .beginner)
        XCTAssertEqual(AchievementLevel.level(for: 100), .responsible)
        XCTAssertEqual(AchievementLevel.level(for: 299), .responsible)
        XCTAssertEqual(AchievementLevel.level(for: 300), .smartPayer)
        XCTAssertEqual(AchievementLevel.level(for: 599), .smartPayer)
        XCTAssertEqual(AchievementLevel.level(for: 600), .financialChampion)
        XCTAssertEqual(AchievementLevel.level(for: 999), .financialChampion)
        XCTAssertEqual(AchievementLevel.level(for: 1000), .debtFreeMaster)
    }

    func testDueDateMonitoringOverdueDetectionAndSettlementClearsOverdue() async throws {
        let persistence = try PersistenceService(inMemory: true)
        let rewardsService = RewardPointsService(persistenceService: persistence)
        let notifications = MockNotificationService()
        let txService = TransactionService(
            persistenceService: persistence,
            rewardPointsService: rewardsService,
            notificationService: notifications
        )

        let calendar = Calendar.current
        let today = Date()
        let fiveDaysAgo = calendar.date(byAdding: .day, value: -5, to: today)!
        let tenDaysAgo = calendar.date(byAdding: .day, value: -10, to: today)!
        let threeDaysAhead = calendar.date(byAdding: .day, value: 3, to: today)!

        // Overdue by 5 days
        let overdueLoan = try txService.createTransaction(
            personName: "Rahul",
            transactionType: .lent,
            amount: 2000,
            transactionDate: tenDaysAgo,
            dueDate: fiveDaysAgo,
            paymentFrequency: .oneTime,
            category: "Personal",
            description: "Medical",
            notes: "",
            notificationsEnabled: true
        )

        // Due today
        let dueTodayLoan = try txService.createTransaction(
            personName: "Neha",
            transactionType: .borrowed,
            amount: 500,
            transactionDate: fiveDaysAgo,
            dueDate: today,
            paymentFrequency: .weekly,
            category: "Dining & Food",
            description: "Lunch",
            notes: "",
            notificationsEnabled: true
        )

        // Upcoming
        let upcomingLoan = try txService.createTransaction(
            personName: "Karan",
            transactionType: .lent,
            amount: 1200,
            transactionDate: today,
            dueDate: threeDaysAhead,
            paymentFrequency: .monthly,
            category: "Rent & Utilities",
            description: "Electricity",
            notes: "",
            notificationsEnabled: true
        )

        let reportBefore = DueDateMonitoringService.evaluate(
            records: [overdueLoan, dueTodayLoan, upcomingLoan],
            referenceDate: today,
            calendar: calendar
        )
        XCTAssertEqual(reportBefore.overduePayments.map(\.id), [overdueLoan.id])
        XCTAssertEqual(reportBefore.dueTodayPayments.map(\.id), [dueTodayLoan.id])
        XCTAssertEqual(reportBefore.upcomingPayments.map(\.id), [upcomingLoan.id])
        XCTAssertEqual(overdueLoan.overdueDays(relativeTo: today, calendar: calendar), 5)
        XCTAssertEqual(reportBefore.totalOverdueAmount, 2000)

        await DueDateMonitoringService.syncDueNotifications(
            records: [overdueLoan, dueTodayLoan, upcomingLoan],
            notificationService: notifications,
            notificationsEnabled: true,
            referenceDate: today
        )
        XCTAssertTrue(notifications.immediateOverdueRecordIDs.contains(overdueLoan.id))

        // Scenario 10: Settle overdue loan -> status becomes Paid, NO LONGER overdue
        _ = try txService.recordRepayment(
            to: overdueLoan,
            amount: 2000,
            repaymentDate: today,
            notes: "Settled overdue",
            notificationsEnabled: true
        )
        XCTAssertEqual(overdueLoan.paymentStatus(relativeTo: today, calendar: calendar), .paid)
        XCTAssertFalse(overdueLoan.isOverdue(relativeTo: today, calendar: calendar))
        XCTAssertEqual(overdueLoan.overdueDays(relativeTo: today, calendar: calendar), 0)
    }
}
