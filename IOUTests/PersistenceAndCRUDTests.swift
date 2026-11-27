import SwiftData
import XCTest
@testable import IOU

@MainActor
final class PersistenceAndCRUDTests: XCTestCase {
    func testCreateEditDeleteAndSwiftDataPersistenceAcrossContexts() throws {
        let service = try PersistenceService(inMemory: true)
        let today = Date()
        let due = Calendar.current.date(byAdding: .day, value: 15, to: today)!

        // Create
        let created = try service.createRecord(
            personName: "Siddharth",
            transactionType: .lent,
            amount: 5000,
            transactionDate: today,
            dueDate: due,
            category: "Business",
            description: "Equipment deposit",
            notes: "Return via bank transfer"
        )
        try service.addRepayment(to: created, amount: 2000, repaymentDate: today, notes: "First installment")

        // Verify persistence from a separate ModelContext sharing the same container
        let verificationContext = ModelContext(service.container)
        let fetchedFromOtherContext = try verificationContext.fetch(FetchDescriptor<IOURecord>())
        XCTAssertEqual(fetchedFromOtherContext.count, 1)
        XCTAssertEqual(fetchedFromOtherContext.first?.personName, "Siddharth")
        XCTAssertEqual(fetchedFromOtherContext.first?.repayments.count, 1)
        XCTAssertEqual(fetchedFromOtherContext.first?.outstandingAmount, 3000)

        // Edit fails if amount < already repaid
        XCTAssertThrowsError(
            try service.updateRecord(
                created,
                personName: "Siddharth",
                amount: 1500,
                dueDate: due,
                description: "Updated",
                category: "Business",
                notes: ""
            )
        )

        // Valid edit preserves repayments
        try service.updateRecord(
            created,
            personName: "Siddharth K.",
            amount: 6000,
            dueDate: due,
            description: "Updated equipment deposit",
            category: "Business",
            notes: "Updated note"
        )
        XCTAssertEqual(created.personName, "Siddharth K.")
        XCTAssertEqual(created.amount, 6000)
        XCTAssertEqual(created.repayments.count, 1)
        XCTAssertEqual(created.outstandingAmount, 4000)
        XCTAssertEqual(created.settlementStatus, .partiallyPaid)

        // Delete cascades repayments
        try service.deleteRecord(created)
        XCTAssertEqual(try service.fetchAllRecords().count, 0)
        let remainingRepayments = try service.context.fetch(FetchDescriptor<Repayment>())
        XCTAssertEqual(remainingRepayments.count, 0)
    }
}
