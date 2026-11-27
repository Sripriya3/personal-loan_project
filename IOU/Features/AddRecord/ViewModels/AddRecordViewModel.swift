import Foundation
import Observation

/// Manages form state, validation, and SwiftData persistence for creating new IOU records.
@MainActor
@Observable
final class AddRecordViewModel {
    var personName: String = ""
    var transactionType: TransactionType = .lent
    var amountText: String = ""
    var transactionDate: Date = Date()
    var dueDate: Date = Calendar.current.date(byAdding: .day, value: 14, to: Date()) ?? Date()
    var category: String = "Personal"
    var recordDescription: String = ""
    var notes: String = ""

    var validationError: String?
    var hasAttemptedSubmit: Bool = false
    var isSubmitting: Bool = false

    var parsedAmount: Decimal? {
        Decimal.parseAmount(amountText)
    }

    var liveValidationMessage: String? {
        FinanceCalculationService.validateRecordInput(
            personName: personName,
            amount: parsedAmount,
            transactionDate: transactionDate,
            dueDate: dueDate
        )
    }

    var canSubmit: Bool {
        liveValidationMessage == nil && !isSubmitting
    }

    func submit(container: DependencyContainer) -> IOURecord? {
        hasAttemptedSubmit = true
        if let error = liveValidationMessage {
            validationError = error
            return nil
        }

        guard let amount = parsedAmount else {
            validationError = "Please enter a valid amount."
            return nil
        }

        isSubmitting = true
        defer { isSubmitting = false }

        do {
            let record = try container.persistenceService.createRecord(
                personName: personName,
                transactionType: transactionType,
                amount: amount,
                transactionDate: transactionDate,
                dueDate: dueDate,
                category: category,
                description: recordDescription,
                notes: notes
            )
            container.syncNotifications(for: record)
            container.refreshRecords()
            resetForm()
            return record
        } catch {
            validationError = error.localizedDescription
            return nil
        }
    }

    func resetForm() {
        personName = ""
        transactionType = .lent
        amountText = ""
        let now = Date()
        transactionDate = now
        dueDate = Calendar.current.date(byAdding: .day, value: 14, to: now) ?? now
        category = "Personal"
        recordDescription = ""
        notes = ""
        validationError = nil
        hasAttemptedSubmit = false
    }
}
