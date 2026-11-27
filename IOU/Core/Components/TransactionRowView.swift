import SwiftUI

/// Reusable transaction card row used across Home, People, and Transactions screens.
struct TransactionRowView: View {
    let record: IOURecord

    private var typeColor: Color {
        AppTheme.color(for: record.transactionType)
    }

    private var status: PaymentStatus {
        record.paymentStatus
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: record.transactionType.systemImage)
                    .font(.title3)
                    .foregroundStyle(typeColor)
                    .frame(width: 40, height: 40)
                    .background(typeColor.opacity(0.14))
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 6) {
                        Text(record.personName)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(AppTheme.textPrimary)
                            .lineLimit(1)

                        Text("• \(record.transactionType.shortLabel)")
                            .font(.caption.weight(.medium))
                            .foregroundStyle(typeColor)
                    }

                    if !record.recordDescription.isEmpty {
                        Text(record.recordDescription)
                            .font(.caption)
                            .foregroundStyle(AppTheme.textSecondary)
                            .lineLimit(1)
                    } else {
                        Text("\(record.category) • \(record.paymentFrequency.displayName)")
                            .font(.caption)
                            .foregroundStyle(AppTheme.textSecondary)
                    }
                }

                Spacer(minLength: 8)

                VStack(alignment: .trailing, spacing: 4) {
                    CurrencyText(
                        amount: record.outstandingAmount > .zero ? record.outstandingAmount : record.amount,
                        font: .subheadline.weight(.bold),
                        color: AppTheme.textPrimary
                    )

                    if record.settlementStatus == .partiallyPaid {
                        HStack(spacing: 3) {
                            Text("of")
                                .font(.caption2)
                                .foregroundStyle(AppTheme.textSecondary)
                            CurrencyText(
                                amount: record.amount,
                                font: .caption2,
                                color: AppTheme.textSecondary
                            )
                        }
                    } else {
                        Text(status == .paid ? "Paid" : "Outstanding")
                            .font(.caption2)
                            .foregroundStyle(AppTheme.textSecondary)
                    }
                }
            }

            if record.totalRepaid > .zero && status != .paid {
                ProgressBarView(
                    progress: record.repaymentProgress,
                    tint: typeColor,
                    height: 6
                )
            }

            HStack {
                StatusBadgeView(
                    paymentStatus: status,
                    overdueDays: record.overdueDays()
                )

                Spacer()

                Text(record.dueDate.dueStatusText(isSettled: status == .paid))
                    .font(.caption2.weight(.medium))
                    .foregroundStyle(status == .overdue ? AppTheme.danger : AppTheme.textSecondary)
            }
        }
        .padding(14)
        .background(AppTheme.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: AppTheme.cardCornerRadius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: AppTheme.cardCornerRadius, style: .continuous)
                .stroke(
                    status == .overdue ? AppTheme.danger.opacity(0.45) : AppTheme.border.opacity(0.65),
                    lineWidth: 1
                )
        )
    }
}
