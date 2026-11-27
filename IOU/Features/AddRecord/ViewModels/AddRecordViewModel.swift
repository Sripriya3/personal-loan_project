import Foundation
import Observation

/// Manages form state, duplicate prevention, validation, and SwiftData persistence for creating new IOU records.
@MainActor
@Observable
final class AddRecordViewModel {
    var personName: String = ""
    var transactionType: TransactionType = .lent
    var amountText: String = ""
    var transactionDate: Date = Date()
    var dueDate: Date = Calendar.current.date(byAdding: .day, value: 14, to: Date()) ?? Date()
    var paymentFrequency: PaymentFrequency = .oneTime
    var category: String = "Personal"
    var recordDescription: String = ""
    var notes: String = ""

    var validationError: String?
    var hasAttemptedSubmit: Bool = false
    var isSubmitting: Bool = false
    var showDuplicateConfirmation: Bool = false

    init(initialType: TransactionType = .lent, initialPersonName: String = "") {
        self.transactionType = initialType
        self.personName = initialPersonName
    }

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

    func submit(container: DependencyContainer, allowDuplicate: Bool = false) -> IOURecord? {
        hasAttemptedSubmit = true
        if let error = liveValidationMessage {
            validationError = error
            return nil
        }

        guard let amount = parsedAmount else {
            validationError = "Please enter a valid amount."
            return nil
        }

        if !allowDuplicate,
           container.transactionService.findPotentialDuplicate(
               personName: personName,
               transactionType: transactionType,
               amount: amount,
               transactionDate: transactionDate,
               in: container.records
           ) != nil {
            showDuplicateConfirmation = true
            return nil
        }

        isSubmitting = true
        defer { isSubmitting = false }

        do {
            let record = try container.transactionService.createTransaction(
                personName: personName,
                transactionType: transactionType,
                amount: amount,
                transactionDate: transactionDate,
                dueDate: dueDate,
                paymentFrequency: paymentFrequency,
                category: category,
                description: recordDescription,
                notes: notes,
                notificationsEnabled: container.notificationsEnabled
            )
            container.refreshRecords()
            resetForm()
            return record
        } catch {
            validationError = error.localizedDescription
            return nil
        }
    }

    func resetForm(keepType: Bool = false, keepPerson: Bool = false) {
        if !keepPerson {
            personName = ""
        }
        if !keepType {
            transactionType = .lent
        }
        amountText = ""
        let now = Date()
        transactionDate = now
        dueDate = Calendar.current.date(byAdding: .day, value: 14, to: now) ?? now
        paymentFrequency = .oneTime
        category = "Personal"
        recordDescription = ""
        notes = ""
        validationError = nil
        hasAttemptedSubmit = false
        showDuplicateConfirmation = false
    }
}
