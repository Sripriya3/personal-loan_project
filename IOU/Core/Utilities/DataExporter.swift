import Foundation

/// Serializes and restores IOU records, repayments, and reward logs as portable JSON/CSV backups.
enum DataExporter {
    struct ExportRepayment: Codable {
        let id: UUID
        let amount: Decimal
        let repaymentDate: Date
        let notes: String
    }

    struct ExportRecord: Codable {
        let id: UUID
        let personName: String
        let transactionType: String
        let originalAmount: Decimal
        let totalRepaid: Decimal
        let outstandingAmount: Decimal
        let settlementStatus: String
        let paymentFrequency: String?
        let transactionDate: Date
        let dueDate: Date
        let category: String
        let description: String
        let notes: String
        let createdAt: Date
        let updatedAt: Date
        let repayments: [ExportRepayment]
    }

    static func exportJSON(records: [IOURecord]) throws -> URL {
        let payload = records.map { record in
            ExportRecord(
                id: record.id,
                personName: record.personName,
                transactionType: record.transactionType.rawValue,
                originalAmount: record.amount,
                totalRepaid: record.totalRepaid,
                outstandingAmount: record.outstandingAmount,
                settlementStatus: record.settlementStatus.rawValue,
                paymentFrequency: record.paymentFrequency.rawValue,
                transactionDate: record.transactionDate,
                dueDate: record.dueDate,
                category: record.category,
                description: record.recordDescription,
                notes: record.notes,
                createdAt: record.createdAt,
                updatedAt: record.updatedAt,
                repayments: record.sortedRepayments.map {
                    ExportRepayment(
                        id: $0.id,
                        amount: $0.amount,
                        repaymentDate: $0.repaymentDate,
                        notes: $0.notes
                    )
                }
            )
        }

        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        let data = try encoder.encode(payload)

        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("IOU_Backup_\(timestampSuffix()).json")
        try data.write(to: url, options: .atomic)
        return url
    }

    /// Restores records and repayments from a JSON backup exported by `exportJSON(records:)`, skipping existing IDs.
    @MainActor
    static func importJSONBackup(from url: URL, into persistenceService: PersistenceService) throws -> Int {
        let accessed = url.startAccessingSecurityScopedResource()
        defer {
            if accessed { url.stopAccessingSecurityScopedResource() }
        }

        let data = try Data(contentsOf: url)
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let decoded = try decoder.decode([ExportRecord].self, from: data)

        let existingIDs = Set(try persistenceService.fetchAllRecords().map(\.id))
        var importedCount = 0

        for item in decoded where !existingIDs.contains(item.id) {
            let type = TransactionType(rawValue: item.transactionType) ?? .lent
            let freq = PaymentFrequency(rawValue: item.paymentFrequency ?? "") ?? .oneTime
            let person = try persistenceService.findOrCreatePerson(named: item.personName)

            let record = IOURecord(
                id: item.id,
                personName: item.personName,
                transactionType: type,
                amount: item.originalAmount.roundedCurrency,
                transactionDate: item.transactionDate,
                dueDate: item.dueDate,
                paymentFrequency: freq,
                category: item.category,
                recordDescription: item.description,
                notes: item.notes,
                createdAt: item.createdAt,
                updatedAt: item.updatedAt,
                person: person
            )
            persistenceService.context.insert(record)

            for rep in item.repayments {
                let repayment = Repayment(
                    id: rep.id,
                    amount: rep.amount.roundedCurrency,
                    repaymentDate: rep.repaymentDate,
                    notes: rep.notes,
                    createdAt: rep.repaymentDate,
                    record: record
                )
                record.repayments.append(repayment)
                persistenceService.context.insert(repayment)
            }
            importedCount += 1
        }

        try persistenceService.saveContext()
        return importedCount
    }

    static func exportCSV(records: [IOURecord]) throws -> URL {
        let iso = ISO8601DateFormatter()
        var lines: [String] = [
            "ID,Person,Type,OriginalAmount,TotalRepaid,Outstanding,Status,Frequency,TransactionDate,DueDate,Category,Description,Notes,RepaymentCount"
        ]

        for record in records {
            let fields: [String] = [
                record.id.uuidString,
                csvEscape(record.personName),
                csvEscape(record.transactionType.rawValue),
                "\(record.amount)",
                "\(record.totalRepaid)",
                "\(record.outstandingAmount)",
                csvEscape(record.paymentStatus.rawValue),
                csvEscape(record.paymentFrequency.rawValue),
                iso.string(from: record.transactionDate),
                iso.string(from: record.dueDate),
                csvEscape(record.category),
                csvEscape(record.recordDescription),
                csvEscape(record.notes),
                "\(record.repayments.count)"
            ]
            lines.append(fields.joined(separator: ","))
        }

        let content = lines.joined(separator: "\n")
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("IOU_Export_\(timestampSuffix()).csv")
        try content.write(to: url, atomically: true, encoding: .utf8)
        return url
    }

    private static func csvEscape(_ value: String) -> String {
        let escaped = value.replacingOccurrences(of: "\"", with: "\"\"")
        return "\"\(escaped)\""
    }

    private static func timestampSuffix() -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyyMMdd_HHmmss"
        return formatter.string(from: Date())
    }
}
