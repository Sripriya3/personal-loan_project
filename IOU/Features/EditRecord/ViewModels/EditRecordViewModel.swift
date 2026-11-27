import Foundation
import Observation

/// Manages editing an existing IOU record while protecting repayment integrity.
@MainActor
@Observable
final class EditRecordViewModel {
    let record: IOURecord

    var personName: String
    var amountText: String
    var dueDate: Date
    var paymentFrequency: PaymentFrequency
    var recordDescription: String
    var category: String
    var notes: String

    var validationError: String?
    var hasAttemptedSubmit: Bool = false
    var isSubmitting: Bool = false

    init(record: IOURecord) {
        self.record = record
        self.personName = record.personName
        self.amountText = CurrencyFormatter.editableString(for: record.amount)
        self.dueDate = record.dueDate
        self.paymentFrequency = record.paymentFrequency
        self.recordDescription = record.recordDescription
        self.category = record.category
        self.notes = record.notes
    }

    var parsedAmount: Decimal? {
        Decimal.parseAmount(amountText)
    }

    var liveValidationMessage: String? {
        FinanceCalculationService.validateRecordInput(
            personName: personName,
            amount: parsedAmount,
            transactionDate: record.transactionDate,
            dueDate: dueDate,
            minimumAmount: record.totalRepaid
        )
    }

    var canSave: Bool {
        liveValidationMessage == nil && !isSubmitting
    }

    func save(container: DependencyContainer) -> Bool {
        hasAttemptedSubmit = true
        if let error = liveValidationMessage {
            validationError = error
            return false
        }

        guard let amount = parsedAmount else {
            validationError = "Please enter a valid amount."
            return false
        }

        isSubmitting = true
        defer { isSubmitting = false }

        do {
            try container.transactionService.updateTransaction(
                record,
                personName: personName,
                amount: amount,
                dueDate: dueDate,
                paymentFrequency: paymentFrequency,
                description: recordDescription,
                category: category,
                notes: notes,
                notificationsEnabled: container.notificationsEnabled
            )
            container.refreshRecords()
            return true
        } catch {
            validationError = error.localizedDescription
            return false
        }
    }
}
