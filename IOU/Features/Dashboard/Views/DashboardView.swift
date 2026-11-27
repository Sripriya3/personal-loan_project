import SwiftUI

/// Redesigned fintech Home Dashboard with personalized header, overview card, quick actions, due monitoring, and rewards.
struct DashboardView: View {
    @Environment(DependencyContainer.self) private var container
    @Environment(AppCoordinator.self) private var coordinator

    @AppStorage(AppConstants.StorageKeys.userDisplayName)
    private var userDisplayName: String = "Account Owner"

    @AppStorage(AppConstants.StorageKeys.userAvatarColorHex)
    private var userAvatarColorHex: String = "#4169E1"

    @State private var viewModel = DashboardViewModel()

    private var snapshot: DashboardViewModel.Snapshot {
        _ = container.dataVersion
        return viewModel.makeSnapshot(
            from: container.records,
            rewards: container.rewardTransactions,
            rewardService: container.rewardPointsService
        )
    }

    private var userInitials: String {
        let parts = userDisplayName.split(whereSeparator: { $0.isWhitespace }).prefix(2)
        let letters = parts.compactMap { $0.first.map { String($0).uppercased() } }.joined()
        return letters.isEmpty ? "IO" : letters
    }

    var body: some View {
        let current = snapshot

        ScrollView {
            VStack(spacing: AppTheme.sectionSpacing) {
                topGreetingHeader(overdueCount: current.dueReport.overduePayments.count)

                financialOverviewCard(summary: current.summary)

                quickActionsSection(hasActiveRecords: current.summary.activeIOUCount > 0)

                if !current.dueReport.overduePayments.isEmpty {
                    overdueAlertSection(records: current.dueReport.overduePayments)
                }

                if !current.dueReport.activeDueListChronological.isEmpty {
                    upcomingPaymentsSection(records: current.dueReport.activeDueListChronological)
                }

                rewardPointsHomeCard(rewardSummary: current.rewardSummary)

                if container.records.isEmpty {
                    EmptyStateView(
                        title: "No IOUs Tracked Yet",
                        message: "Use Lend Money or Borrow Money above to start tracking your balances and earn reward points.",
                        actionTitle: "Lend Money"
                    ) {
                        coordinator.presentAddRecord(type: .lent)
                    }
                    .background(AppTheme.cardBackground)
                    .clipShape(RoundedRectangle(cornerRadius: AppTheme.cardCornerRadius, style: .continuous))
                } else {
                    recentTransactionsSection(records: current.recentTransactions)
                }
            }
            .padding(.horizontal, AppTheme.horizontalPadding)
            .padding(.vertical, 12)
        }
        .background(AppTheme.background)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .navigationBar)
        .navigationDestination(for: UUID.self) { recordId in
            RecordDetailView(recordId: recordId)
        }
    }

    // MARK: - Top Greeting Section

    private func topGreetingHeader(overdueCount: Int) -> some View {
        HStack(spacing: 12) {
            Button {
                coordinator.selectedTab = .profile
            } label: {
                Text(userInitials)
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(.white)
                    .frame(width: 44, height: 44)
                    .background(Color(hex: userAvatarColorHex))
                    .clipShape(Circle())
            }
            .accessibilityLabel("Open Profile")

            VStack(alignment: .leading, spacing: 2) {
                Text("\(DashboardViewModel.greeting()), \(userDisplayName)")
                    .font(.headline.weight(.bold))
                    .foregroundStyle(AppTheme.textPrimary)
                    .lineLimit(1)

                Text(Date().formatted(.dateTime.weekday(.wide).day().month(.abbreviated).year().locale(Locale(identifier: "en_IN@numbers=latn"))))
                    .font(.caption)
                    .foregroundStyle(AppTheme.textSecondary)
            }

            Spacer()

            Button {
                if overdueCount > 0 {
                    coordinator.openTransactions(filter: .overdue)
                } else {
                    coordinator.selectedTab = .profile
                }
            } label: {
                ZStack(alignment: .topTrailing) {
                    Image(systemName: overdueCount > 0 ? "bell.badge.fill" : "bell.fill")
                        .font(.title3)
                        .foregroundStyle(overdueCount > 0 ? AppTheme.danger : AppTheme.textPrimary)
                        .frame(width: 40, height: 40)
                        .background(AppTheme.cardBackground)
                        .clipShape(Circle())
                        .overlay(
                            Circle()
                                .stroke(AppTheme.border.opacity(0.8), lineWidth: 1)
                        )

                    if overdueCount > 0 {
                        Text("\(overdueCount)")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 5)
                            .padding(.vertical, 2)
                            .background(AppTheme.danger)
                            .clipShape(Capsule())
                            .offset(x: 3, y: -3)
                    }
                }
            }
            .accessibilityLabel("Payment Notifications")
        }
    }

    // MARK: - Main Financial Overview Card

    private func financialOverviewCard(summary: DashboardSummary) -> some View {
        let totalReceived = summary.totalRepaidReceivables

        return VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("TOTAL OUTSTANDING BALANCE")
                        .font(.caption2.weight(.bold))
                        .tracking(1.0)
                        .foregroundStyle(Color.white.opacity(0.68))

                    CurrencyText(
                        amount: summary.totalOutstandingBalance,
                        font: .system(size: 30, weight: .bold, design: .rounded),
                        color: .white
                    )
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 2) {
                    Text("Net Position")
                        .font(.caption2)
                        .foregroundStyle(Color.white.opacity(0.68))
                    CurrencyText(
                        amount: summary.netPosition,
                        font: .subheadline.weight(.bold),
                        color: summary.netPosition >= .zero ? AppTheme.softMint : AppTheme.danger,
                        showPlusPrefix: true
                    )
                }
            }

            Divider()
                .overlay(Color.white.opacity(0.14))

            HStack(spacing: 12) {
                overviewMetricCell(
                    title: "Money Lent",
                    amount: summary.totalLent,
                    color: AppTheme.softMint
                )

                overviewMetricCell(
                    title: "Money Borrowed",
                    amount: summary.totalBorrowed,
                    color: AppTheme.danger
                )

                overviewMetricCell(
                    title: "Received",
                    amount: totalReceived,
                    color: Color(hex: "#60A5FA")
                )
            }
        }
        .padding(18)
        .background(AppTheme.navy)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .shadow(color: AppTheme.navy.opacity(0.16), radius: 12, y: 6)
    }

    private func overviewMetricCell(title: String, amount: Decimal, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption2)
                .foregroundStyle(Color.white.opacity(0.70))
                .lineLimit(1)

            CurrencyText(
                amount: amount,
                font: .subheadline.weight(.bold),
                color: color
            )
            .minimumScaleFactor(0.75)
            .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
        .background(Color.white.opacity(0.06))
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    // MARK: - Quick Actions

    private func quickActionsSection(hasActiveRecords: Bool) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Quick Actions")
                .font(.headline)
                .foregroundStyle(AppTheme.textPrimary)

            LazyVGrid(columns: [
                GridItem(.flexible(), spacing: 10),
                GridItem(.flexible(), spacing: 10),
                GridItem(.flexible(), spacing: 10),
                GridItem(.flexible(), spacing: 10)
            ], spacing: 10) {
                quickActionButton(
                    title: "Lend Money",
                    icon: "arrow.up.right.circle.fill",
                    tint: AppTheme.emerald
                ) {
                    coordinator.presentAddRecord(type: .lent)
                }

                quickActionButton(
                    title: "Borrow Money",
                    icon: "arrow.down.left.circle.fill",
                    tint: AppTheme.danger
                ) {
                    coordinator.presentAddRecord(type: .borrowed)
                }

                quickActionButton(
                    title: "Record Repayment",
                    icon: "banknote.fill",
                    tint: AppTheme.primaryBlue
                ) {
                    coordinator.showQuickRepaymentSheet = true
                }
                .opacity(hasActiveRecords ? 1.0 : 0.65)

                quickActionButton(
                    title: "Add Person",
                    icon: "person.badge.plus",
                    tint: AppTheme.warning
                ) {
                    coordinator.showAddPersonSheet = true
                }
            }
        }
    }

    private func quickActionButton(
        title: String,
        icon: String,
        tint: Color,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            VStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(tint)
                    .frame(width: 40, height: 40)
                    .background(tint.opacity(0.14))
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

                Text(title)
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(AppTheme.textPrimary)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .minimumScaleFactor(0.85)
            }
            .frame(maxWidth: .infinity, minHeight: 88)
            .padding(.horizontal, 6)
            .padding(.vertical, 10)
            .background(AppTheme.cardBackground)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(AppTheme.border.opacity(0.65), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }

    // MARK: - Overdue Alert Section

    private func overdueAlertSection(records: [IOURecord]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label("Overdue Alerts (\(records.count))", systemImage: "exclamationmark.triangle.fill")
                    .font(.headline)
                    .foregroundStyle(AppTheme.danger)

                Spacer()

                Button("View All") {
                    coordinator.openTransactions(filter: .overdue)
                }
                .font(.caption.weight(.semibold))
                .foregroundStyle(AppTheme.primaryBlue)
            }

            ForEach(records.prefix(3)) { record in
                let days = record.overdueDays()
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(record.personName)
                                .font(.subheadline.weight(.bold))
                                .foregroundStyle(AppTheme.textPrimary)

                            Text("\(days) \(days == 1 ? "day" : "days") overdue • Due \(record.dueDate.formattedMedium)")
                                .font(.caption)
                                .foregroundStyle(AppTheme.danger)
                        }

                        Spacer()

                        CurrencyText(
                            amount: record.outstandingAmount,
                            font: .subheadline.weight(.bold),
                            color: AppTheme.danger
                        )
                    }

                    HStack {
                        StatusBadgeView(paymentStatus: .overdue, overdueDays: days)
                        Spacer()
                        NavigationLink(value: record.id) {
                            Text("View Details")
                                .font(.caption.weight(.semibold))
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(AppTheme.danger.opacity(0.14))
                                .foregroundStyle(AppTheme.danger)
                                .clipShape(Capsule())
                        }
                    }
                }
                .padding(14)
                .background(AppTheme.cardBackground)
                .clipShape(RoundedRectangle(cornerRadius: AppTheme.cardCornerRadius, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: AppTheme.cardCornerRadius, style: .continuous)
                        .stroke(AppTheme.danger.opacity(0.45), lineWidth: 1.2)
                )
            }
        }
    }

    // MARK: - Upcoming Payments Section

    private func upcomingPaymentsSection(records: [IOURecord]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Upcoming Payments")
                    .font(.headline)
                    .foregroundStyle(AppTheme.textPrimary)

                Spacer()

                Button("See Schedule") {
                    coordinator.openTransactions(filter: .upcoming)
                }
                .font(.caption.weight(.semibold))
                .foregroundStyle(AppTheme.primaryBlue)
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(records.prefix(6)) { record in
                        let daysLeft = record.daysUntilDue()
                        NavigationLink(value: record.id) {
                            VStack(alignment: .leading, spacing: 10) {
                                HStack {
                                    Text(record.personName)
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(AppTheme.textPrimary)
                                        .lineLimit(1)

                                    Spacer()

                                    StatusBadgeView(paymentStatus: record.paymentStatus)
                                }

                                CurrencyText(
                                    amount: record.outstandingAmount,
                                    font: .title3.weight(.bold),
                                    color: AppTheme.textPrimary
                                )

                                HStack {
                                    Text("Due \(record.dueDate.formattedShort)")
                                        .font(.caption2)
                                        .foregroundStyle(AppTheme.textSecondary)

                                    Spacer()

                                    Text(daysLeft == 0 ? "Today" : "\(daysLeft)d left")
                                        .font(.caption2.weight(.semibold))
                                        .foregroundStyle(daysLeft == 0 ? AppTheme.warning : AppTheme.primaryBlue)
                                }
                            }
                            .padding(14)
                            .frame(width: 215, alignment: .leading)
                            .background(AppTheme.cardBackground)
                            .clipShape(RoundedRectangle(cornerRadius: AppTheme.cardCornerRadius, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: AppTheme.cardCornerRadius, style: .continuous)
                                    .stroke(AppTheme.border.opacity(0.7), lineWidth: 1)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    // MARK: - Reward Points Card

    private func rewardPointsHomeCard(rewardSummary: RewardDashboardSummary) -> some View {
        Button {
            coordinator.selectedTab = .rewards
        } label: {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    HStack(spacing: 10) {
                        Image(systemName: rewardSummary.currentLevel.badgeSymbol)
                            .font(.title3.weight(.semibold))
                            .foregroundStyle(AppTheme.emerald)
                            .frame(width: 38, height: 38)
                            .background(AppTheme.emerald.opacity(0.15))
                            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))

                        VStack(alignment: .leading, spacing: 2) {
                            Text("\(rewardSummary.totalPoints) pts")
                                .font(.headline.weight(.bold))
                                .foregroundStyle(AppTheme.textPrimary)
                                .monospacedDigit()

                            Text("Level: \(rewardSummary.currentLevel.title)")
                                .font(.caption)
                                .foregroundStyle(AppTheme.textSecondary)
                        }
                    }

                    Spacer()

                    if let next = rewardSummary.nextLevel {
                        Text("\(rewardSummary.pointsToNextLevel) pts to \(next.title)")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(AppTheme.primaryBlue)
                    } else {
                        Text("Max Level")
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(AppTheme.emerald)
                    }
                }

                ProgressBarView(
                    progress: rewardSummary.progressToNextLevel,
                    tint: AppTheme.emerald,
                    height: 8
                )

                if let latest = rewardSummary.recentTransactions.first {
                    HStack {
                        Image(systemName: "sparkles")
                            .font(.caption2)
                            .foregroundStyle(AppTheme.emerald)
                        Text("Recent: +\(latest.points) pts • \(latest.reason)")
                            .font(.caption2)
                            .foregroundStyle(AppTheme.textSecondary)
                            .lineLimit(1)
                    }
                } else {
                    Text("Complete on-time repayments to earn reward points and level up.")
                        .font(.caption2)
                        .foregroundStyle(AppTheme.textSecondary)
                }
            }
            .padding(16)
            .background(AppTheme.cardBackground)
            .clipShape(RoundedRectangle(cornerRadius: AppTheme.cardCornerRadius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: AppTheme.cardCornerRadius, style: .continuous)
                    .stroke(AppTheme.border.opacity(0.7), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }

    // MARK: - Recent Transactions

    private func recentTransactionsSection(records: [IOURecord]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Recent Transactions")
                    .font(.headline)
                    .foregroundStyle(AppTheme.textPrimary)

                Spacer()

                Button("See All") {
                    coordinator.openTransactions(filter: .all)
                }
                .font(.caption.weight(.semibold))
                .foregroundStyle(AppTheme.primaryBlue)
            }

            ForEach(records) { record in
                NavigationLink(value: record.id) {
                    TransactionRowView(record: record)
                }
                .buttonStyle(.plain)
            }
        }
    }
}
