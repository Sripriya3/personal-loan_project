import XCTest
@testable import IOU

@MainActor
final class RepaymentAndSettlementTests: XCTestCase {
    private var service: PersistenceService!

    override func setUp() async throws {
        service = try PersistenceService(inMemory: true)
    }

    func testPartialAndFullRepaymentTransitionsSettlementStatus() throws {
        let record = try service.createRecord(
            personName: "Aarav",
            transactionType: .lent,
            amount: Decimal(string: "1000")!,
            transactionDate: Date(),
            dueDate: Calendar.current.date(byAdding: .day, value: 10, to: Date())!,
            category: "Personal",
            description: "Trip advance",
            notes: ""
        )

        XCTAssertEqual(record.settlementStatus, .pending)
        XCTAssertEqual(record.outstandingAmount, Decimal(string: "1000")!)
        XCTAssertEqual(record.repaymentProgress, 0, accuracy: 0.0001)

        // Partial repayment
        try service.addRepayment(to: record, amount: Decimal(string: "400")!, repaymentDate: Date(), notes: "UPI")
        XCTAssertEqual(record.settlementStatus, .partiallyPaid)
        XCTAssertEqual(record.totalRepaid, Decimal(string: "400")!)
        XCTAssertEqual(record.outstandingAmount, Decimal(string: "600")!)
        XCTAssertEqual(record.repaymentProgress, 0.4, accuracy: 0.0001)

        // Final full repayment
        try service.addRepayment(to: record, amount: Decimal(string: "600")!, repaymentDate: Date(), notes: "Cash")
        XCTAssertEqual(record.settlementStatus, .settled)
        XCTAssertEqual(record.totalRepaid, Decimal(string: "1000")!)
        XCTAssertEqual(record.outstandingAmount, .zero)
        XCTAssertEqual(record.repaymentProgress, 1.0, accuracy: 0.0001)
    }

    func testOverpaymentAndZeroRepaymentAreRejected() throws {
        let record = try service.createRecord(
            personName: "Priya",
            transactionType: .borrowed,
            amount: Decimal(string: "500")!,
            transactionDate: Date(),
            dueDate: Calendar.current.date(byAdding: .day, value: 5, to: Date())!,
            category: "Dining & Food",
            description: "Dinner",
            notes: ""
        )

        XCTAssertThrowsError(
            try service.addRepayment(to: record, amount: .zero, repaymentDate: Date(), notes: "")
        )
        XCTAssertThrowsError(
            try service.addRepayment(to: record, amount: Decimal(string: "-50")!, repaymentDate: Date(), notes: "")
        )
        XCTAssertThrowsError(
            try service.addRepayment(to: record, amount: Decimal(string: "500.01")!, repaymentDate: Date(), notes: "")
        )
        XCTAssertEqual(record.repayments.count, 0)
        XCTAssertEqual(record.settlementStatus, .pending)
    }

    func testOverdueDetectionExcludesSettledAndFutureRecords() throws {
        let calendar = Calendar.current
        let today = Date()
        let yesterday = calendar.date(byAdding: .day, value: -1, to: today)!
        let twoDaysAgo = calendar.date(byAdding: .day, value: -2, to: today)!
        let tomorrow = calendar.date(byAdding: .day, value: 1, to: today)!

        let overduePending = IOURecord(
            personName: "Vikram",
            transactionType: .lent,
            amount: 300,
            transactionDate: twoDaysAgo,
            dueDate: yesterday
        )
        XCTAssertTrue(overduePending.isOverdue(relativeTo: today, calendar: calendar))

        let dueToday = IOURecord(
            personName: "Neha",
            transactionType: .lent,
            amount: 300,
            transactionDate: twoDaysAgo,
            dueDate: today
        )
        XCTAssertFalse(dueToday.isOverdue(relativeTo: today, calendar: calendar))

        let future = IOURecord(
            personName: "Rohan",
            transactionType: .borrowed,
            amount: 300,
            transactionDate: today,
            dueDate: tomorrow
        )
        XCTAssertFalse(future.isOverdue(relativeTo: today, calendar: calendar))

        let settledPastDue = try service.createRecord(
            personName: "Kiran",
            transactionType: .lent,
            amount: 200,
            transactionDate: twoDaysAgo,
            dueDate: yesterday,
            category: "Personal",
            description: "Coffee",
            notes: ""
        )
        try service.addRepayment(to: settledPastDue, amount: 200, repaymentDate: today, notes: "")
        XCTAssertEqual(settledPastDue.settlementStatus, .settled)
        XCTAssertFalse(settledPastDue.isOverdue(relativeTo: today, calendar: calendar))
    }
}
