import Foundation
import SwiftData

enum PersistenceError: LocalizedError, Equatable {
    case invalidRecord(String)
    case invalidRepayment(String)
    case invalidPerson(String)
    case saveFailed(String)

    var errorDescription: String? {
        switch self {
        case .invalidRecord(let message):
            return message
        case .invalidRepayment(let message):
            return message
        case .invalidPerson(let message):
            return message
        case .saveFailed(let message):
            return message
        }
    }
}

/// Encapsulates SwiftData ModelContainer setup and validated CRUD operations across all domain models.
@MainActor
final class PersistenceService {
    let container: ModelContainer
    let context: ModelContext

    init(inMemory: Bool = false) throws {
        let schema = Schema([
            IOURecord.self,
            Repayment.self,
            PersonProfile.self,
            RewardTransaction.self
        ])
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: inMemory)
        self.container = try ModelContainer(for: schema, configurations: [configuration])
        self.context = ModelContext(container)
        self.context.autosaveEnabled = true
    }

    // MARK: - Fetch

    func fetchAllRecords() throws -> [IOURecord] {
        let descriptor = FetchDescriptor<IOURecord>(
            sortBy: [SortDescriptor(\.createdAt, order: .reverse)]
        )
        return try context.fetch(descriptor)
    }

    func fetchAllPeople() throws -> [PersonProfile] {
        let descriptor = FetchDescriptor<PersonProfile>(
            sortBy: [SortDescriptor(\.name, order: .forward)]
        )
        return try context.fetch(descriptor)
    }

    func fetchAllRewardTransactions() throws -> [RewardTransaction] {
        let descriptor = FetchDescriptor<RewardTransaction>(
            sortBy: [SortDescriptor(\.earnedAt, order: .reverse)]
        )
        return try context.fetch(descriptor)
    }

    // MARK: - People

    @discardableResult
    func findOrCreatePerson(
        named name: String,
        contactNote: String = "",
        avatarColorHex: String? = nil
    ) throws -> PersonProfile {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            throw PersistenceError.invalidPerson("Person name cannot be empty.")
        }

        let normalized = trimmed.lowercased()
        let existing = try fetchAllPeople().first { $0.normalizedName == normalized }
        if let existing {
            if !contactNote.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                existing.contactNote = contactNote.trimmingCharacters(in: .whitespacesAndNewlines)
                existing.updatedAt = Date()
            }
            return existing
        }

        let palette = AppConstants.avatarPaletteHex
        let chosenColor = avatarColorHex ?? palette[abs(normalized.hashValue) % palette.count]
        let profile = PersonProfile(
            name: trimmed,
            contactNote: contactNote.trimmingCharacters(in: .whitespacesAndNewlines),
            avatarColorHex: chosenColor
        )
        context.insert(profile)
        try saveContext()
        return profile
    }

    // MARK: - Records

    @discardableResult
    func createRecord(
        personName: String,
        transactionType: TransactionType,
        amount: Decimal,
        transactionDate: Date,
        dueDate: Date,
        paymentFrequency: PaymentFrequency = .oneTime,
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

        let trimmedName = personName.trimmingCharacters(in: .whitespacesAndNewlines)
        let linkedPerson = try findOrCreatePerson(named: trimmedName)

        let now = Date()
        let record = IOURecord(
            personName: trimmedName,
            transactionType: transactionType,
            amount: amount.roundedCurrency,
            transactionDate: transactionDate,
            dueDate: dueDate,
            paymentFrequency: paymentFrequency,
            category: category.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "Personal" : category,
            recordDescription: description.trimmingCharacters(in: .whitespacesAndNewlines),
            notes: notes.trimmingCharacters(in: .whitespacesAndNewlines),
            createdAt: now,
            updatedAt: now,
            person: linkedPerson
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
        paymentFrequency: PaymentFrequency = .oneTime,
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

        let trimmedName = personName.trimmingCharacters(in: .whitespacesAndNewlines)
        let linkedPerson = try findOrCreatePerson(named: trimmedName)

        record.personName = trimmedName
        record.person = linkedPerson
        record.amount = amount.roundedCurrency
        record.dueDate = dueDate
        record.paymentFrequency = paymentFrequency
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

    func insertRewardTransaction(_ reward: RewardTransaction) throws {
        context.insert(reward)
        try saveContext()
    }

    func deleteRecord(_ record: IOURecord) throws {
        context.delete(record)
        try saveContext()
    }

    func deleteAllRecords() throws {
        for record in try fetchAllRecords() {
            context.delete(record)
        }
        for person in try fetchAllPeople() {
            context.delete(person)
        }
        for reward in try fetchAllRewardTransactions() {
            context.delete(reward)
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
