import SwiftUI

/// Visualizes overall repayment completion across receivables and payables.
struct RepaymentProgressCard: View {
    let summary: DashboardSummary

    private var receivableProgress: Double {
        guard summary.totalLent > .zero else { return 0 }
        let paid = NSDecimalNumber(decimal: summary.totalRepaidReceivables).doubleValue
        let total = NSDecimalNumber(decimal: summary.totalLent).doubleValue
        return total > 0 ? min(max(paid / total, 0), 1) : 0
    }

    private var payableProgress: Double {
        guard summary.totalBorrowed > .zero else { return 0 }
        let paid = NSDecimalNumber(decimal: summary.totalRepaidPayables).doubleValue
        let total = NSDecimalNumber(decimal: summary.totalBorrowed).doubleValue
        return total > 0 ? min(max(paid / total, 0), 1) : 0
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Repayment Progress")
                        .font(.headline)
                        .foregroundStyle(AppTheme.textPrimary)

                    Text("\(summary.settledIOUCount) of \(summary.totalRecordCount) IOUs fully settled")
                        .font(.caption)
                        .foregroundStyle(AppTheme.textSecondary)
                }

                Spacer()

                Text("\(Int((summary.overallRepaymentProgress * 100).rounded()))%")
                    .font(.title3.weight(.bold))
                    .foregroundStyle(AppTheme.mint)
                    .monospacedDigit()
            }

            ProgressBarView(
                progress: summary.overallRepaymentProgress,
                tint: AppTheme.mint,
                height: 10
            )

            VStack(spacing: 10) {
                progressRow(
                    title: "Receivables Collected",
                    repaid: summary.totalRepaidReceivables,
                    total: summary.totalLent,
                    progress: receivableProgress,
                    tint: AppTheme.mint
                )

                progressRow(
                    title: "Payables Repaid",
                    repaid: summary.totalRepaidPayables,
                    total: summary.totalBorrowed,
                    progress: payableProgress,
                    tint: AppTheme.primaryBlue
                )
            }
            .padding(.top, 4)
        }
        .padding(AppTheme.cardPadding)
        .background(AppTheme.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: AppTheme.cardCornerRadius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: AppTheme.cardCornerRadius, style: .continuous)
                .stroke(AppTheme.border.opacity(0.65), lineWidth: 1)
        )
    }

    private func progressRow(
        title: String,
        repaid: Decimal,
        total: Decimal,
        progress: Double,
        tint: Color
    ) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(title)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(AppTheme.textSecondary)

                Spacer()

                HStack(spacing: 4) {
                    CurrencyText(amount: repaid, font: .caption.weight(.semibold), color: AppTheme.textPrimary)
                    Text("/")
                        .font(.caption)
                        .foregroundStyle(AppTheme.textSecondary)
                    CurrencyText(amount: total, font: .caption, color: AppTheme.textSecondary)
                }
            }

            ProgressBarView(progress: progress, tint: tint, height: 6)
        }
    }
}
