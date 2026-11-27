import Foundation

/// Repayment schedule frequency for a loan or IOU.
enum PaymentFrequency: String, Codable, CaseIterable, Identifiable, Sendable {
    case oneTime = "One-Time"
    case weekly = "Weekly"
    case biweekly = "Bi-Weekly"
    case monthly = "Monthly"

    var id: String { rawValue }
    var displayName: String { rawValue }
}
