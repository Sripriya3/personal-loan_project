import Foundation
import SwiftData

/// Represents a single partial or full repayment applied to an IOU record.
@Model
final class Repayment {
    var id: UUID
    var amount: Decimal
    var repaymentDate: Date
    var notes: String
    var createdAt: Date
    var record: IOURecord?

    init(
        id: UUID = UUID(),
        amount: Decimal,
        repaymentDate: Date = Date(),
        notes: String = "",
        createdAt: Date = Date(),
        record: IOURecord? = nil
    ) {
        self.id = id
        self.amount = amount
        self.repaymentDate = repaymentDate
        self.notes = notes
        self.createdAt = createdAt
        self.record = record
    }
}
