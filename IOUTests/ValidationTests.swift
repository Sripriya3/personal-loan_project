import XCTest
@testable import IOU

final class ValidationTests: XCTestCase {
    func testRecordInputValidationRules() {
        let today = Date()
        let yesterday = Calendar.current.date(byAdding: .day, value: -1, to: today)!
        let tomorrow = Calendar.current.date(byAdding: .day, value: 1, to: today)!

        XCTAssertNotNil(
            FinanceCalculationService.validateRecordInput(
                personName: "   ",
                amount: 100,
                transactionDate: today,
                dueDate: tomorrow
            )
        )

        XCTAssertNotNil(
            FinanceCalculationService.validateRecordInput(
                personName: "Riya",
                amount: 0,
                transactionDate: today,
                dueDate: tomorrow
            )
        )

        XCTAssertNotNil(
            FinanceCalculationService.validateRecordInput(
                personName: "Riya",
                amount: 100,
                transactionDate: today,
                dueDate: yesterday
            )
        )

        XCTAssertNotNil(
            FinanceCalculationService.validateRecordInput(
                personName: "Riya",
                amount: 400,
                transactionDate: today,
                dueDate: tomorrow,
                minimumAmount: 500
            )
        )

        XCTAssertNil(
            FinanceCalculationService.validateRecordInput(
                personName: "Riya",
                amount: 500,
                transactionDate: today,
                dueDate: today,
                minimumAmount: 500
            )
        )
    }

    func testRepaymentValidationRules() {
        XCTAssertNotNil(FinanceCalculationService.validateRepaymentInput(amount: nil, outstandingAmount: 500))
        XCTAssertNotNil(FinanceCalculationService.validateRepaymentInput(amount: 0, outstandingAmount: 500))
        XCTAssertNotNil(FinanceCalculationService.validateRepaymentInput(amount: -10, outstandingAmount: 500))
        XCTAssertNotNil(FinanceCalculationService.validateRepaymentInput(amount: 501, outstandingAmount: 500))
        XCTAssertNil(FinanceCalculationService.validateRepaymentInput(amount: 500, outstandingAmount: 500))
    }
}
