import XCTest
@testable import IOU

@MainActor
final class SearchFilterSortTests: XCTestCase {
    func testCombinedSearchFilterAndSorting() throws {
        let service = try PersistenceService(inMemory: true)
        let calendar = Calendar.current
        let today = Date()
        let past = calendar.date(byAdding: .day, value: -3, to: today)!
        let earlier = calendar.date(byAdding: .day, value: -5, to: today)!
        let nextWeek = calendar.date(byAdding: .day, value: 7, to: today)!

        let r1 = try service.createRecord(
            personName: "Ananya Sharma",
            transactionType: .lent,
            amount: 1500,
            transactionDate: earlier,
            dueDate: past,
            category: "Travel",
            description: "Goa flight ticket",
            notes: ""
        )

        let r2 = try service.createRecord(
            personName: "Rahul Verma",
            transactionType: .borrowed,
            amount: 800,
            transactionDate: today,
            dueDate: nextWeek,
            category: "Dining & Food",
            description: "Team lunch",
            notes: ""
        )

        let r3 = try service.createRecord(
            personName: "Ananya Rao",
            transactionType: .splitBill,
            amount: 2500,
            transactionDate: today,
            dueDate: nextWeek,
            category: "Rent & Utilities",
            description: "WiFi and electricity",
            notes: ""
        )
        try service.addRepayment(to: r3, amount: 500, repaymentDate: today, notes: "")

        let all = [r1, r2, r3]

        // Search by person name + sort by highest amount
        let ananyaHigh = FinanceCalculationService.filterAndSortRecords(
            all,
            searchText: "ananya",
            filter: .all,
            sortOption: .highestAmount,
            referenceDate: today
        )
        XCTAssertEqual(ananyaHigh.map(\.id), [r3.id, r1.id])

        // Search by description
        let flightSearch = FinanceCalculationService.filterAndSortRecords(
            all,
            searchText: "flight",
            filter: .lent,
            sortOption: .newestFirst,
            referenceDate: today
        )
        XCTAssertEqual(flightSearch.map(\.id), [r1.id])

        // Filter Overdue
        let overdue = FinanceCalculationService.filterAndSortRecords(
            all,
            searchText: "",
            filter: .overdue,
            sortOption: .dueDate,
            referenceDate: today
        )
        XCTAssertEqual(overdue.map(\.id), [r1.id])

        // Filter Partially Paid
        let partial = FinanceCalculationService.filterAndSortRecords(
            all,
            searchText: "",
            filter: .partiallyPaid,
            sortOption: .lowestAmount,
            referenceDate: today
        )
        XCTAssertEqual(partial.map(\.id), [r3.id])

        // Filter Borrowed
        let borrowed = FinanceCalculationService.filterAndSortRecords(
            all,
            searchText: "",
            filter: .borrowed,
            sortOption: .oldestFirst,
            referenceDate: today
        )
        XCTAssertEqual(borrowed.map(\.id), [r2.id])
    }
}
