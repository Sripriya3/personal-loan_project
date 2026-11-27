import XCTest
@testable import IOU

@MainActor
final class PeopleAndAnalyticsTests: XCTestCase {
    func testIndependentPeopleDebtAllocationAndFilters() throws {
        let persistence = try PersistenceService(inMemory: true)
        let calendar = Calendar.current
        let today = Date()
        let pastDue = calendar.date(byAdding: .day, value: -2, to: today)!
        let nextWeek = calendar.date(byAdding: .day, value: 7, to: today)!

        // Person 1: Aarav owes me (lent 1000, repaid 400 -> remaining 600, overdue)
        let aaravLoan = try persistence.createRecord(
            personName: "Aarav",
            transactionType: .lent,
            amount: 1000,
            transactionDate: pastDue,
            dueDate: pastDue,
            category: "Personal",
            description: "Ticket",
            notes: ""
        )
        try persistence.addRepayment(to: aaravLoan, amount: 400, repaymentDate: today, notes: "UPI")

        // Person 2: Maya (I owe 800)
        _ = try persistence.createRecord(
            personName: "Maya",
            transactionType: .borrowed,
            amount: 800,
            transactionDate: today,
            dueDate: nextWeek,
            category: "Dining & Food",
            description: "Dinner",
            notes: ""
        )

        // Person 3: Kabir (settled)
        let kabirLoan = try persistence.createRecord(
            personName: "Kabir",
            transactionType: .splitBill,
            amount: 500,
            transactionDate: today,
            dueDate: nextWeek,
            category: "Travel",
            description: "Cab",
            notes: ""
        )
        try persistence.addRepayment(to: kabirLoan, amount: 500, repaymentDate: today, notes: "Done")

        let summaries = PeopleManagementService.buildSummaries(
            people: try persistence.fetchAllPeople(),
            records: try persistence.fetchAllRecords(),
            referenceDate: today,
            calendar: calendar
        )

        XCTAssertEqual(summaries.count, 3)
        XCTAssertEqual(PeopleManagementService.filterPeople(summaries, searchText: "", filter: .owesMe).map(\.name), ["Aarav"])
        XCTAssertEqual(PeopleManagementService.filterPeople(summaries, searchText: "", filter: .iOwe).map(\.name), ["Maya"])
        XCTAssertEqual(PeopleManagementService.filterPeople(summaries, searchText: "", filter: .overdue).map(\.name), ["Aarav"])
        XCTAssertEqual(PeopleManagementService.filterPeople(summaries, searchText: "", filter: .settled).map(\.name), ["Kabir"])
    }

    func testAnalyticsDuplicateDetectionAndBackupRestore() throws {
        let persistence = try PersistenceService(inMemory: true)
        let rewards = RewardPointsService(persistenceService: persistence)
        let txService = TransactionService(
            persistenceService: persistence,
            rewardPointsService: rewards,
            notificationService: NotificationService()
        )

        let today = Date()
        let nextWeek = Calendar.current.date(byAdding: .day, value: 7, to: today)!

        let record = try txService.createTransaction(
            personName: "Riya",
            transactionType: .lent,
            amount: 1500,
            transactionDate: today,
            dueDate: nextWeek,
            paymentFrequency: .monthly,
            category: "Personal",
            description: "Advance",
            notes: "",
            notificationsEnabled: false
        )

        // Duplicate detection
        let duplicate = txService.findPotentialDuplicate(
            personName: "riya ",
            transactionType: .lent,
            amount: 1500,
            transactionDate: today,
            in: try persistence.fetchAllRecords()
        )
        XCTAssertEqual(duplicate?.id, record.id)

        _ = try txService.recordRepayment(
            to: record,
            amount: 500,
            repaymentDate: today,
            notes: "Part",
            notificationsEnabled: false
        )

        let analytics = TransactionService.computeAnalytics(
            records: try persistence.fetchAllRecords(),
            referenceDate: today
        )
        XCTAssertEqual(analytics.totalLent, 1500)
        XCTAssertEqual(analytics.totalRecovered, 500)
        XCTAssertEqual(analytics.totalOutstandingDebt, 1000)
        XCTAssertEqual(analytics.onTimePaymentPercentage, 100, accuracy: 0.01)

        // Export & Restore Backup into a fresh store
        let backupURL = try DataExporter.exportJSON(records: try persistence.fetchAllRecords())
        let freshPersistence = try PersistenceService(inMemory: true)
        let restoredCount = try DataExporter.importJSONBackup(from: backupURL, into: freshPersistence)
        XCTAssertEqual(restoredCount, 1)

        let restoredRecords = try freshPersistence.fetchAllRecords()
        XCTAssertEqual(restoredRecords.count, 1)
        XCTAssertEqual(restoredRecords.first?.personName, "Riya")
        XCTAssertEqual(restoredRecords.first?.repayments.count, 1)
        XCTAssertEqual(restoredRecords.first?.outstandingAmount, 1000)
    }
}
