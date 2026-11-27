import Foundation
import Observation

/// Manages partial and full repayment submissions with overpayment and duplicate-submit guards.
@MainActor
@Observable
final class AddRepaymentViewModel {
    let record: IOURecord

    var amountText: String = ""
    var repaymentDate: Date = Date()
    var notes: String = ""

    var validationError: String?
    var hasAttemptedSubmit: Bool = false
    var isSubmitting: Bool = false

    init(record: IOURecord) {
        self.record = record
    }

    var parsedAmount: Decimal? {
        Decimal.parseAmount(amountText)
    }

    var liveValidationMessage: String? {
        FinanceCalculationService.validateRepaymentInput(
            amount: parsedAmount,
            outstandingAmount: record.outstandingAmount
        )
    }

    var canSubmit: Bool {
        liveValidationMessage == nil && !isSubmitting && record.outstandingAmount > .zero
    }

    func fillFullOutstandingAmount() {
        amountText = CurrencyFormatter.editableString(for: record.outstandingAmount)
        validationError = nil
    }

    func fillHalfOutstandingAmount() {
        let half = (record.outstandingAmount / 2).roundedCurrency
        amountText = CurrencyFormatter.editableString(for: half)
        validationError = nil
    }

    func submit(container: DependencyContainer) -> Bool {
        guard !isSubmitting else { return false }
        hasAttemptedSubmit = true

        if let error = liveValidationMessage {
            validationError = error
            return false
        }

        guard let amount = parsedAmount else {
            validationError = "Please enter a valid repayment amount."
            return false
        }

        isSubmitting = true
        defer { isSubmitting = false }

        do {
            _ = try container.persistenceService.addRepayment(
                to: record,
                amount: amount,
                repaymentDate: repaymentDate,
                notes: notes
            )
            container.syncNotifications(for: record)
            container.refreshRecords()
            return true
        } catch {
            validationError = error.localizedDescription
            return false
        }
    }
}
