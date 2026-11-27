import Foundation
import SwiftData

/// Persistent person profile for person-wise debt allocation and tracking.
@Model
final class PersonProfile {
    var id: UUID
    var name: String
    var normalizedName: String
    var contactNote: String
    var avatarColorHex: String
    var createdAt: Date
    var updatedAt: Date

    @Relationship(deleteRule: .nullify, inverse: \IOURecord.person)
    var records: [IOURecord] = []

    init(
        id: UUID = UUID(),
        name: String,
        contactNote: String = "",
        avatarColorHex: String = "#4169E1",
        createdAt: Date = Date(),
        updatedAt: Date = Date()
    ) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        self.id = id
        self.name = trimmed
        self.normalizedName = trimmed.lowercased()
        self.contactNote = contactNote
        self.avatarColorHex = avatarColorHex
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    var initials: String {
        let parts = name
            .split(whereSeparator: { $0.isWhitespace })
            .prefix(2)
        let letters = parts.compactMap { $0.first.map { String($0).uppercased() } }.joined()
        return letters.isEmpty ? "?" : letters
    }
}
