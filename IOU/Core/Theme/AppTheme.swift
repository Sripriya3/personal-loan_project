import SwiftUI

/// Centralized fintech design system tokens for IOU.
enum AppTheme {
    // MARK: - Brand & Semantic Colors
    static let navy = Color(hex: "#101827")
    static let primaryBlue = Color(hex: "#4169E1")
    static let mint = Color(hex: "#10B981")          // Emerald Green accent
    static let emerald = Color(hex: "#10B981")
    static let softMint = Color(hex: "#36CFA2")
    static let lightBackground = Color(hex: "#F4F6FA")
    static let darkBackground = Color(hex: "#0B1220")
    static let darkCard = Color(hex: "#172235")
    static let danger = Color(hex: "#DC4C4C")        // Muted Red for overdue/borrowed
    static let warning = Color(hex: "#F59E0B")       // Amber for warnings/due today

    // MARK: - Adaptive Surface Colors
    static let background = Color.adaptive(light: lightBackground, dark: darkBackground)
    static let cardBackground = Color.adaptive(light: .white, dark: darkCard)
    static let secondaryCardBackground = Color.adaptive(
        light: Color(hex: "#EEF2F7"),
        dark: Color(hex: "#1E2B42")
    )
    static let border = Color.adaptive(
        light: Color(hex: "#E2E8F0"),
        dark: Color(hex: "#26354F")
    )

    // MARK: - Adaptive Typography Colors
    static let textPrimary = Color.adaptive(light: navy, dark: Color(hex: "#F8FAFC"))
    static let textSecondary = Color.adaptive(
        light: Color(hex: "#64748B"),
        dark: Color(hex: "#94A3B8")
    )

    // MARK: - Layout Tokens
    static let cardCornerRadius: CGFloat = 18
    static let smallCornerRadius: CGFloat = 12
    static let horizontalPadding: CGFloat = 16
    static let cardPadding: CGFloat = 16
    static let sectionSpacing: CGFloat = 18

    // MARK: - Semantic Helpers
    static func color(for type: TransactionType) -> Color {
        switch type {
        case .lent:
            return emerald
        case .borrowed:
            return danger
        case .splitBill:
            return primaryBlue
        }
    }

    static func color(for status: SettlementStatus, isOverdue: Bool = false) -> Color {
        if isOverdue && status != .settled {
            return danger
        }
        switch status {
        case .pending:
            return warning
        case .partiallyPaid:
            return primaryBlue
        case .settled:
            return emerald
        }
    }

    static func color(for paymentStatus: PaymentStatus) -> Color {
        switch paymentStatus {
        case .upcoming:
            return primaryBlue
        case .dueToday:
            return warning
        case .partiallyPaid:
            return Color(hex: "#0EA5E9")
        case .paid:
            return emerald
        case .overdue:
            return danger
        }
    }
}
