import SwiftUI

/// Pill badge displaying due-date aware payment status or settlement status.
struct StatusBadgeView: View {
    let paymentStatus: PaymentStatus
    var overdueDays: Int = 0

    init(paymentStatus: PaymentStatus, overdueDays: Int = 0) {
        self.paymentStatus = paymentStatus
        self.overdueDays = overdueDays
    }

    init(status: SettlementStatus, isOverdue: Bool, overdueDays: Int = 0) {
        if status == .settled {
            self.paymentStatus = .paid
        } else if isOverdue {
            self.paymentStatus = .overdue
        } else if status == .partiallyPaid {
            self.paymentStatus = .partiallyPaid
        } else {
            self.paymentStatus = .upcoming
        }
        self.overdueDays = overdueDays
    }

    private var badgeColor: Color {
        AppTheme.color(for: paymentStatus)
    }

    private var labelText: String {
        if paymentStatus == .overdue && overdueDays > 0 {
            return "Overdue • \(overdueDays)d"
        }
        return paymentStatus.displayName
    }

    var body: some View {
        Label(labelText, systemImage: paymentStatus.systemImage)
            .font(.caption2.weight(.semibold))
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .foregroundStyle(badgeColor)
            .background(badgeColor.opacity(0.14))
            .clipShape(Capsule())
    }
}
