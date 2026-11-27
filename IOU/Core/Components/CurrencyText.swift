import SwiftUI

/// Displays a Decimal monetary amount formatted with the active currency preference.
struct CurrencyText: View {
    let amount: Decimal
    var font: Font = .body
    var color: Color = AppTheme.textPrimary
    var showPlusPrefix: Bool = false

    @AppStorage(AppConstants.StorageKeys.selectedCurrencyCode)
    private var currencyCode: String = SupportedCurrency.inr.rawValue

    var body: some View {
        let formatted = CurrencyFormatter.format(absDecimal(amount), currencyCode: currencyCode)
        let prefix = amount < .zero ? "-" : (showPlusPrefix && amount > .zero ? "+" : "")
        Text("\(prefix)\(formatted)")
            .font(font)
            .foregroundStyle(color)
            .monospacedDigit()
    }

    private func absDecimal(_ value: Decimal) -> Decimal {
        value < .zero ? -value : value
    }
}
