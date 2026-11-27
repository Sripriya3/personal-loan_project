import Foundation

extension Date {
    /// Medium date string suitable for record rows and details (e.g., "27 Nov 2026").
    var formattedMedium: String {
        formatted(.dateTime.day().month(.abbreviated).year().locale(Locale(identifier: "en_IN@numbers=latn")))
    }

    /// Compact date string without year when appropriate, or short numeric.
    var formattedShort: String {
        formatted(.dateTime.day().month(.abbreviated).locale(Locale(identifier: "en_IN@numbers=latn")))
    }

    /// Relative due description for dashboard and list badges.
    func dueStatusText(isSettled: Bool, referenceDate: Date = Date(), calendar: Calendar = .current) -> String {
        if isSettled {
            return "Settled"
        }

        let startDue = calendar.startOfDay(for: self)
        let startToday = calendar.startOfDay(for: referenceDate)
        let days = calendar.dateComponents([.day], from: startToday, to: startDue).day ?? 0

        if days < 0 {
            let overdueDays = abs(days)
            return overdueDays == 1 ? "1 day overdue" : "\(overdueDays) days overdue"
        } else if days == 0 {
            return "Due today"
        } else if days == 1 {
            return "Due tomorrow"
        } else if days <= 7 {
            return "Due in \(days) days"
        } else {
            return "Due \(formattedMedium)"
        }
    }
}
