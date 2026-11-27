import Foundation

/// Gamified achievement tiers earned through on-time repayments and settlements.
enum AchievementLevel: Int, CaseIterable, Identifiable, Sendable {
    case beginner = 0
    case responsible = 1
    case smartPayer = 2
    case financialChampion = 3
    case debtFreeMaster = 4

    var id: Int { rawValue }

    var title: String {
        switch self {
        case .beginner: return "Beginner"
        case .responsible: return "Responsible"
        case .smartPayer: return "Smart Payer"
        case .financialChampion: return "Financial Champion"
        case .debtFreeMaster: return "Debt-Free Master"
        }
    }

    var minimumPoints: Int {
        switch self {
        case .beginner: return 0
        case .responsible: return 100
        case .smartPayer: return 300
        case .financialChampion: return 600
        case .debtFreeMaster: return 1000
        }
    }

    var nextLevel: AchievementLevel? {
        AchievementLevel(rawValue: rawValue + 1)
    }

    var badgeSymbol: String {
        switch self {
        case .beginner: return "leaf.fill"
        case .responsible: return "shield.checkered"
        case .smartPayer: return "bolt.shield.fill"
        case .financialChampion: return "crown.fill"
        case .debtFreeMaster: return "sparkles"
        }
    }

    static func level(for points: Int) -> AchievementLevel {
        switch points {
        case ..<100:
            return .beginner
        case 100..<300:
            return .responsible
        case 300..<600:
            return .smartPayer
        case 600..<1000:
            return .financialChampion
        default:
            return .debtFreeMaster
        }
    }

    static func progressToNextLevel(for points: Int) -> Double {
        let current = level(for: points)
        guard let next = current.nextLevel else {
            return 1.0
        }
        let span = Double(next.minimumPoints - current.minimumPoints)
        guard span > 0 else { return 1.0 }
        let earnedInTier = Double(max(0, points - current.minimumPoints))
        return min(max(earnedInTier / span, 0), 1)
    }

    static func pointsRemainingForNextLevel(for points: Int) -> Int {
        let current = level(for: points)
        guard let next = current.nextLevel else { return 0 }
        return max(0, next.minimumPoints - points)
    }
}
