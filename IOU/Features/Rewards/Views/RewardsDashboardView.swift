import SwiftUI

/// Gamified Rewards dashboard showing points, achievement tiers, streaks, and reward transaction history.
struct RewardsDashboardView: View {
    @Environment(DependencyContainer.self) private var container
    @State private var viewModel = RewardsViewModel()

    private var summary: RewardDashboardSummary {
        _ = container.dataVersion
        return viewModel.summary(from: container)
    }

    var body: some View {
        let current = summary

        ScrollView {
            VStack(spacing: AppTheme.sectionSpacing) {
                pointsHeroCard(current)

                metricsGrid(current)

                achievementLevelsCard(current)

                rulesGuideCard

                recentPointsActivityCard(current)
            }
            .padding(.horizontal, AppTheme.horizontalPadding)
            .padding(.vertical, 14)
        }
        .background(AppTheme.background)
        .navigationTitle("Rewards")
    }

    private func pointsHeroCard(_ summary: RewardDashboardSummary) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("TOTAL REWARD POINTS")
                        .font(.caption2.weight(.bold))
                        .tracking(1.0)
                        .foregroundStyle(Color.white.opacity(0.68))

                    Text("\(summary.totalPoints)")
                        .font(.system(size: 38, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                        .monospacedDigit()
                }

                Spacer()

                Label(summary.currentLevel.title, systemImage: summary.currentLevel.badgeSymbol)
                    .font(.caption.weight(.bold))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 7)
                    .background(AppTheme.emerald.opacity(0.22))
                    .foregroundStyle(AppTheme.softMint)
                    .clipShape(Capsule())
            }

            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    if let next = summary.nextLevel {
                        Text("Progress to \(next.title)")
                            .font(.caption)
                            .foregroundStyle(Color.white.opacity(0.78))
                        Spacer()
                        Text("\(summary.pointsToNextLevel) pts left")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(AppTheme.softMint)
                    } else {
                        Text("Highest Tier Unlocked")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(AppTheme.softMint)
                        Spacer()
                    }
                }

                ProgressBarView(
                    progress: summary.progressToNextLevel,
                    tint: AppTheme.softMint,
                    height: 10
                )
            }
        }
        .padding(20)
        .background(AppTheme.navy)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private func metricsGrid(_ summary: RewardDashboardSummary) -> some View {
        LazyVGrid(columns: [
            GridItem(.flexible(), spacing: 12),
            GridItem(.flexible(), spacing: 12)
        ], spacing: 12) {
            MetricCardView(
                title: "This Month",
                countText: "+\(summary.pointsThisMonth)",
                subtitle: "Points earned",
                systemImage: "calendar.badge.plus",
                accentColor: AppTheme.primaryBlue
            )

            MetricCardView(
                title: "Repayments",
                countText: "\(summary.totalSuccessfulRepayments)",
                subtitle: "Verified entries",
                systemImage: "checkmark.circle.fill",
                accentColor: AppTheme.emerald
            )

            MetricCardView(
                title: "On-Time Rate",
                countText: "\(Int(summary.onTimeRepaymentPercentage.rounded()))%",
                subtitle: "\(summary.onTimeRepaymentCount) on time",
                systemImage: "clock.badge.checkmark.fill",
                accentColor: AppTheme.emerald
            )

            MetricCardView(
                title: "On-Time Streak",
                countText: "\(summary.currentOnTimeStreak)",
                subtitle: "3-streak = +25 pts",
                systemImage: "flame.fill",
                accentColor: AppTheme.warning
            )
        }
    }

    private func achievementLevelsCard(_ summary: RewardDashboardSummary) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Achievement Levels")
                .font(.headline)
                .foregroundStyle(AppTheme.textPrimary)

            ForEach(AchievementLevel.allCases) { level in
                let unlocked = summary.totalPoints >= level.minimumPoints
                let isCurrent = summary.currentLevel == level

                HStack(spacing: 12) {
                    Image(systemName: level.badgeSymbol)
                        .font(.body.weight(.semibold))
                        .foregroundStyle(unlocked ? AppTheme.emerald : AppTheme.textSecondary)
                        .frame(width: 34, height: 34)
                        .background((unlocked ? AppTheme.emerald : AppTheme.textSecondary).opacity(0.14))
                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))

                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 6) {
                            Text(level.title)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(AppTheme.textPrimary)

                            if isCurrent {
                                Text("CURRENT")
                                    .font(.system(size: 9, weight: .bold))
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(AppTheme.primaryBlue.opacity(0.16))
                                    .foregroundStyle(AppTheme.primaryBlue)
                                    .clipShape(Capsule())
                            }
                        }

                        Text(levelRangeText(level))
                            .font(.caption)
                            .foregroundStyle(AppTheme.textSecondary)
                    }

                    Spacer()

                    Image(systemName: unlocked ? "checkmark.seal.fill" : "lock.fill")
                        .foregroundStyle(unlocked ? AppTheme.emerald : AppTheme.textSecondary.opacity(0.5))
                }
                .padding(.vertical, 4)
            }
        }
        .padding(16)
        .background(AppTheme.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: AppTheme.cardCornerRadius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: AppTheme.cardCornerRadius, style: .continuous)
                .stroke(AppTheme.border.opacity(0.65), lineWidth: 1)
        )
    }

    private var rulesGuideCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("How to Earn Points")
                .font(.headline)
                .foregroundStyle(AppTheme.textPrimary)

            ruleRow(label: "Record a successful repayment", points: "+10 pts")
            ruleRow(label: "Complete repayment on or before due date", points: "+20 pts")
            ruleRow(label: "Pay full outstanding loan / Settle IOU", points: "+30 pts")
            ruleRow(label: "Maintain 3 consecutive on-time repayments", points: "+25 pts")
        }
        .padding(16)
        .background(AppTheme.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: AppTheme.cardCornerRadius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: AppTheme.cardCornerRadius, style: .continuous)
                .stroke(AppTheme.border.opacity(0.65), lineWidth: 1)
        )
    }

    private func recentPointsActivityCard(_ summary: RewardDashboardSummary) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Recent Points Activity")
                .font(.headline)
                .foregroundStyle(AppTheme.textPrimary)

            if summary.recentTransactions.isEmpty {
                Text("No points earned yet. Record a repayment to start earning rewards.")
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.textSecondary)
                    .padding(.vertical, 6)
            } else {
                ForEach(summary.recentTransactions.prefix(20)) { item in
                    HStack(spacing: 12) {
                        Image(systemName: "star.circle.fill")
                            .font(.title3)
                            .foregroundStyle(AppTheme.emerald)

                        VStack(alignment: .leading, spacing: 2) {
                            Text(item.reason)
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(AppTheme.textPrimary)
                            Text("\(item.ruleType.title) • \(item.earnedAt.formattedMedium)")
                                .font(.caption)
                                .foregroundStyle(AppTheme.textSecondary)
                        }

                        Spacer()

                        Text("+\(item.points)")
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(AppTheme.emerald)
                            .monospacedDigit()
                    }
                    .padding(.vertical, 4)
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(AppTheme.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: AppTheme.cardCornerRadius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: AppTheme.cardCornerRadius, style: .continuous)
                .stroke(AppTheme.border.opacity(0.65), lineWidth: 1)
        )
    }

    private func ruleRow(label: String, points: String) -> some View {
        HStack {
            Text(label)
                .font(.caption)
                .foregroundStyle(AppTheme.textSecondary)
            Spacer()
            Text(points)
                .font(.caption.weight(.bold))
                .foregroundStyle(AppTheme.emerald)
        }
    }

    private func levelRangeText(_ level: AchievementLevel) -> String {
        switch level {
        case .beginner: return "0–99 points"
        case .responsible: return "100–299 points"
        case .smartPayer: return "300–599 points"
        case .financialChampion: return "600–999 points"
        case .debtFreeMaster: return "1000+ points"
        }
    }
}
