import Foundation

extension Decimal {
    /// Formats the Decimal value using the active or specified currency code.
    func formattedCurrency(code: String? = nil) -> String {
        let resolvedCode = code
            ?? UserDefaults.standard.string(forKey: AppConstants.StorageKeys.selectedCurrencyCode)
            ?? SupportedCurrency.inr.rawValue
        return CurrencyFormatter.format(self, currencyCode: resolvedCode)
    }

    /// Normalizes Unicode/regional digits (e.g. Devanagari ४००) to ASCII digits and allows a single decimal separator.
    static func normalizeNumericInput(_ input: String) -> String {
        var result = ""
        var hasDecimalPoint = false

        for ch in input {
            if let digit = ch.wholeNumberValue, (0...9).contains(digit) {
                result.append(String(digit))
            } else if ch == "." && !hasDecimalPoint {
                hasDecimalPoint = true
                result.append(".")
            }
        }
        return result
    }

    /// Parses user input string into a clean Decimal, normalizing regional digits and rejecting non-numeric garbage.
    static func parseAmount(_ input: String) -> Decimal? {
        let trimmed = input
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: ",", with: "")
        guard !trimmed.isEmpty else { return nil }

        // Map any regional Unicode digits to ASCII digits while rejecting letters/symbols.
        var ascii = ""
        var hasDecimalPoint = false
        for ch in trimmed {
            if let digit = ch.wholeNumberValue, (0...9).contains(digit) {
                ascii.append(String(digit))
            } else if ch == "." && !hasDecimalPoint {
                hasDecimalPoint = true
                ascii.append(".")
            } else if ch == "-" && ascii.isEmpty {
                ascii.append("-")
            } else {
                return nil
            }
        }

        guard !ascii.isEmpty, ascii != "-", ascii != "." else { return nil }
        guard let value = Decimal(string: ascii, locale: Locale(identifier: "en_US_POSIX")) else {
            return nil
        }
        guard !value.isNaN else { return nil }
        return value
    }

    /// Rounds the Decimal to 2 decimal places using banker's/plain rounding.
    var roundedCurrency: Decimal {
        var source = self
        var result = Decimal()
        NSDecimalRound(&result, &source, 2, .plain)
        return result
    }
}
