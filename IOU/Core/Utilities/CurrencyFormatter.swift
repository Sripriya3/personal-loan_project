import Foundation

/// Formats Decimal currency amounts with proper Indian grouping for INR and locale-aware grouping for other currencies.
enum CurrencyFormatter {
    static func format(_ amount: Decimal, currencyCode: String = SupportedCurrency.inr.rawValue) -> String {
        let currency = SupportedCurrency(rawValue: currencyCode) ?? .inr
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = currency.rawValue
        formatter.currencySymbol = currency.symbol
        formatter.locale = Locale(identifier: "\(currency.localeIdentifier)@numbers=latn")

        let number = NSDecimalNumber(decimal: amount)
        let hasFractionalPart = amount != amount.roundedCurrency || hasNonZeroDecimals(amount)

        if currency == .jpy {
            formatter.minimumFractionDigits = 0
            formatter.maximumFractionDigits = 0
        } else if hasFractionalPart {
            formatter.minimumFractionDigits = 2
            formatter.maximumFractionDigits = 2
        } else {
            formatter.minimumFractionDigits = 0
            formatter.maximumFractionDigits = 0
        }

        return formatter.string(from: number) ?? "\(currency.symbol)\(number)"
    }

    /// Formats compact input representation for text fields without currency symbol or grouping commas.
    static func editableString(for amount: Decimal) -> String {
        let rounded = amount.roundedCurrency
        let number = NSDecimalNumber(decimal: rounded)
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.usesGroupingSeparator = false
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.minimumFractionDigits = 0
        formatter.maximumFractionDigits = 2
        return formatter.string(from: number) ?? "\(rounded)"
    }

    private static func hasNonZeroDecimals(_ value: Decimal) -> Bool {
        var source = value.roundedCurrency
        var truncated = Decimal()
        NSDecimalRound(&truncated, &source, 0, .down)
        return source != truncated
    }
}
