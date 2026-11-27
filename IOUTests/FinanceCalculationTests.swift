import XCTest
@testable import IOU

final class FinanceCalculationTests: XCTestCase {
    func testIndianCurrencyFormattingUsesLakhsGrouping() {
        let amount = Decimal(string: "125000")!
        let formatted = CurrencyFormatter.format(amount, currencyCode: SupportedCurrency.inr.rawValue)
        XCTAssertTrue(formatted.contains("₹"), "Expected ₹ symbol in \(formatted)")
        XCTAssertTrue(formatted.contains("1,25,000"), "Expected Indian grouping 1,25,000 in \(formatted)")
    }

    func testIndianCurrencyFormattingWithDecimals() {
        let amount = Decimal(string: "10500.75")!
        let formatted = CurrencyFormatter.format(amount, currencyCode: SupportedCurrency.inr.rawValue)
        XCTAssertTrue(formatted.contains("10,500.75"), "Expected 10,500.75 in \(formatted)")
    }

    func testDecimalParsingAndRounding() {
        XCTAssertEqual(Decimal.parseAmount(" 1,250.50 "), Decimal(string: "1250.50"))
        XCTAssertEqual(Decimal.parseAmount("४००"), Decimal(string: "400"))
        XCTAssertEqual(Decimal.normalizeNumericInput("४००.५०abc"), "400.50")
        XCTAssertNil(Decimal.parseAmount(""))
        XCTAssertNil(Decimal.parseAmount("abc"))
        XCTAssertEqual(Decimal(string: "10.556")!.roundedCurrency, Decimal(string: "10.56"))
    }
}
