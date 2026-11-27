import XCTest
@testable import IOU

@MainActor
final class DashboardCalculationTests: XCTestCase {
    func testDashboardSummaryCalculatesAllMetricsAccurately() throws {
        let service = try PersistenceService(inMemory: true)
        let calendar = Calendar.current
        let today = Date()
        let yesterday = calendar.date(byAdding: .day, value: -1, to: today)!
        let nextWeek = calendar.date(byAdding: .day, value: 7, to: today)!

        let lentRecord = try service.createRecord(
            personName: "Kabir",
            transactionType: .lent,
            amount: 2000,
            transactionDate: yesterday,
            dueDate: nextWeek,
            category: "Personal",
            description: "Loan",
            notes: ""
        )
        try service.addRepayment(to: lentRecord, amount: 500, repaymentDate: today, notes: "Part 1")

        let splitRecord = try service.createRecord(
            personName: "Meera",
            transactionType: .splitBill,
            amount: 1000,
            transactionDate: yesterday,
            dueDate: yesterday, // Overdue
            category: "Dining & Food",
            description: "Brunch",
            notes: ""
        )

        let borrowedRecord = try service.createRecord(
            personName: "Arjun",
            transactionType: .borrowed,
            amount: 1200,
            transactionDate: yesterday,
            dueDate: nextWeek,
            category: "Travel",
            description: "Cab",
            notes: ""
        )
        try service.addRepayment(to: borrowedRecord, amount: 1200, repaymentDate: today, notes: "Full")

        let summary = FinanceCalculationService.calculateDashboardSummary(
            from: [lentRecord, splitRecord, borrowedRecord],
            referenceDate: today,
            calendar: calendar
        )

        XCTAssertEqual(summary.totalLent, 3000)
        XCTAssertEqual(summary.totalSplitBill, 1000)
        XCTAssertEqual(summary.totalBorrowed, 1200)
        XCTAssertEqual(summary.outstandingReceivables, 2500)
        XCTAssertEqual(summary.outstandingPayables, 0)
        XCTAssertEqual(summary.netPosition, 2500)
        XCTAssertEqual(summary.activeIOUCount, 2)
        XCTAssertEqual(summary.settledIOUCount, 1)
        XCTAssertEqual(summary.overdueCount, 1)
        XCTAssertEqual(summary.recentActivity.count, 2)
    }

    func testDependencyContainerBumpsVersionAndDashboardSnapshotUpdatesOnAdd() throws {
        let persistence = try PersistenceService(inMemory: true)
        let container = DependencyContainer(persistenceService: persistence)
        let dashboardVM = DashboardViewModel()

        XCTAssertEqual(container.dataVersion, 1)
        XCTAssertEqual(dashboardVM.makeSnapshot(from: container.records).summary.totalLent, .zero)

        let created = try container.persistenceService.createRecord(
            personName: "Dev",
            transactionType: .lent,
            amount: 1500,
            transactionDate: Date(),
            dueDate: Calendar.current.date(byAdding: .day, value: 7, to: Date())!,
            category: "Personal",
            description: "Lunch",
            notes: ""
        )
        container.refreshRecords()

        XCTAssertEqual(container.dataVersion, 2)
        let snapshot = dashboardVM.makeSnapshot(from: container.records)
        XCTAssertEqual(snapshot.summary.totalLent, 1500)
        XCTAssertEqual(snapshot.summary.outstandingReceivables, 1500)
        XCTAssertEqual(snapshot.summary.activeIOUCount, 1)
        XCTAssertEqual(snapshot.recentTransactions.first?.id, created.id)
    }
}
