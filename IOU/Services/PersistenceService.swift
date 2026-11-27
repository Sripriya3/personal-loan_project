import Foundation
import SwiftData

enum PersistenceError: LocalizedError, Equatable {
    case invalidRecord(String)
    case invalidRepayment(String)
    case saveFailed(String)

    var errorDescription: String? {
        switch self {
        case .invalidRecord(let message):
            return message
        case .invalidRepayment(let message):
            return message
        case .saveFailed(let message):
            return message
        }
    }
}

/// Encapsulates SwiftData ModelContainer setup and validated CRUD operations for IOURecord and Repayment.
@MainActor
final class PersistenceService {
    let container: ModelContainer
    let context: ModelContext

    init(inMemory: Bool = false) throws {
        let schema = Schema([IOURecord.self, Repayment.self])
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: inMemory)
        self.container = try ModelContainer(for: schema, configurations: [configuration])
        self.context = ModelContext(container)
        self.context.autosaveEnabled = true
    }

    func fetchAllRecords() throws -> [IOURecord] {
        let descriptor = FetchDescriptor<IOURecord>(
            sortBy: [SortDescriptor(\.createdAt, order: .reverse)]
        )
        return try context.fetch(descriptor)
    }

    @discardableResult
    func createRecord(
        personName: String,
        transactionType: TransactionType,
        amount: Decimal,
        transactionDate: Date,
        dueDate: Date,
        category: String,
        description: String,
        notes: String
    ) throws -> IOURecord {
        let validation = FinanceCalculationService.validateRecordInput(
            personName: personName,
            amount: amount,
            transactionDate: transactionDate,
            dueDate: dueDate,
            minimumAmount: nil
        )
        if let error = validation {
            throw PersistenceError.invalidRecord(error)
        }

        let now = Date()
        let record = IOURecord(
            personName: personName.trimmingCharacters(in: .whitespacesAndNewlines),
            transactionType: transactionType,
            amount: amount.roundedCurrency,
            transactionDate: transactionDate,
            dueDate: dueDate,
            category: category.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "Personal" : category,
            recordDescription: description.trimmingCharacters(in: .whitespacesAndNewlines),
            notes: notes.trimmingCharacters(in: .whitespacesAndNewlines),
            createdAt: now,
            updatedAt: now
        )
        context.insert(record)
        try saveContext()
        return record
    }

    func updateRecord(
        _ record: IOURecord,
        personName: String,
        amount: Decimal,
        dueDate: Date,
        description: String,
        category: String,
        notes: String
    ) throws {
        let validation = FinanceCalculationService.validateRecordInput(
            personName: personName,
            amount: amount,
            transactionDate: record.transactionDate,
            dueDate: dueDate,
            minimumAmount: record.totalRepaid
        )
        if let error = validation {
            throw PersistenceError.invalidRecord(error)
        }

        record.personName = personName.trimmingCharacters(in: .whitespacesAndNewlines)
        record.amount = amount.roundedCurrency
        record.dueDate = dueDate
        record.recordDescription = description.trimmingCharacters(in: .whitespacesAndNewlines)
        record.category = category.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "Personal" : category
        record.notes = notes.trimmingCharacters(in: .whitespacesAndNewlines)
        record.updatedAt = Date()

        try saveContext()
    }

    @discardableResult
    func addRepayment(
        to record: IOURecord,
        amount: Decimal,
        repaymentDate: Date,
        notes: String
    ) throws -> Repayment {
        let roundedAmount = amount.roundedCurrency
        if let error = FinanceCalculationService.validateRepaymentInput(
            amount: roundedAmount,
            outstandingAmount: record.outstandingAmount
        ) {
            throw PersistenceError.invalidRepayment(error)
        }

        let repayment = Repayment(
            amount: roundedAmount,
            repaymentDate: repaymentDate,
            notes: notes.trimmingCharacters(in: .whitespacesAndNewlines),
            createdAt: Date(),
            record: record
        )
        record.repayments.append(repayment)
        record.updatedAt = Date()
        context.insert(repayment)
        try saveContext()
        return repayment
    }

    func deleteRecord(_ record: IOURecord) throws {
        context.delete(record)
        try saveContext()
    }

    func deleteAllRecords() throws {
        let records = try fetchAllRecords()
        for record in records {
            context.delete(record)
        }
        try saveContext()
    }

    func saveContext() throws {
        do {
            if context.hasChanges {
                try context.save()
            }
        } catch {
            throw PersistenceError.saveFailed(error.localizedDescription)
        }
    }
}
