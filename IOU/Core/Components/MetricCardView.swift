import SwiftUI

/// Compact fintech summary card for Dashboard financial metrics.
struct MetricCardView: View {
    let title: String
    let amount: Decimal?
    let countText: String?
    let subtitle: String
    let systemImage: String
    let accentColor: Color

    init(
        title: String,
        amount: Decimal,
        subtitle: String,
        systemImage: String,
        accentColor: Color
    ) {
        self.title = title
        self.amount = amount
        self.countText = nil
        self.subtitle = subtitle
        self.systemImage = systemImage
        self.accentColor = accentColor
    }

    init(
        title: String,
        countText: String,
        subtitle: String,
        systemImage: String,
        accentColor: Color
    ) {
        self.title = title
        self.amount = nil
        self.countText = countText
        self.subtitle = subtitle
        self.systemImage = systemImage
        self.accentColor = accentColor
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(title)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(AppTheme.textSecondary)
                    .lineLimit(1)

                Spacer()

                Image(systemName: systemImage)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(accentColor)
                    .frame(width: 28, height: 28)
                    .background(accentColor.opacity(0.14))
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            }

            if let amount {
                CurrencyText(
                    amount: amount,
                    font: .title3.weight(.bold),
                    color: AppTheme.textPrimary
                )
                .minimumScaleFactor(0.75)
                .lineLimit(1)
            } else if let countText {
                Text(countText)
                    .font(.title3.weight(.bold))
                    .foregroundStyle(AppTheme.textPrimary)
                    .monospacedDigit()
            }

            Text(subtitle)
                .font(.caption2)
                .foregroundStyle(AppTheme.textSecondary)
                .lineLimit(1)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(AppTheme.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: AppTheme.cardCornerRadius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: AppTheme.cardCornerRadius, style: .continuous)
                .stroke(AppTheme.border.opacity(0.65), lineWidth: 1)
        )
    }
}
