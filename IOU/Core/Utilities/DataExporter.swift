import Foundation

/// Serializes IOU records and repayment history into portable JSON or CSV files for local export.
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
            .appendingPathComponent("IOU_Export_\(timestampSuffix()).json")
        try data.write(to: url, options: .atomic)
        return url
    }

    static func exportCSV(records: [IOURecord]) throws -> URL {
        let iso = ISO8601DateFormatter()
        var lines: [String] = [
            "ID,Person,Type,OriginalAmount,TotalRepaid,Outstanding,Status,TransactionDate,DueDate,Category,Description,Notes,RepaymentCount"
        ]

        for record in records {
            let fields: [String] = [
                record.id.uuidString,
                csvEscape(record.personName),
                csvEscape(record.transactionType.rawValue),
                "\(record.amount)",
                "\(record.totalRepaid)",
                "\(record.outstandingAmount)",
                csvEscape(record.settlementStatus.rawValue),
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
