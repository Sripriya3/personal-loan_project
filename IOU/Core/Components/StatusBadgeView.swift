import SwiftUI

/// Pill badge displaying settlement or overdue status.
struct StatusBadgeView: View {
    let status: SettlementStatus
    let isOverdue: Bool

    private var badgeColor: Color {
        AppTheme.color(for: status, isOverdue: isOverdue)
    }

    private var labelText: String {
        if isOverdue && status != .settled {
            return "Overdue"
        }
        return status.displayName
    }

    private var iconName: String {
        if isOverdue && status != .settled {
            return "exclamationmark.triangle.fill"
        }
        return status.systemImage
    }

    var body: some View {
        Label(labelText, systemImage: iconName)
            .font(.caption2.weight(.semibold))
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .foregroundStyle(badgeColor)
            .background(badgeColor.opacity(0.14))
            .clipShape(Capsule())
    }
}
