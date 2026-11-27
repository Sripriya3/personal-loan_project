import SwiftUI

/// Real-time financial dashboard powered by SwiftData calculations and Swift Charts.
struct DashboardView: View {
    @Environment(DependencyContainer.self) private var container
    @Environment(AppCoordinator.self) private var coordinator
    @State private var viewModel = DashboardViewModel()

    private let gridColumns = [
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12)
    ]

    private var snapshot: DashboardViewModel.Snapshot {
        _ = container.dataVersion
        return viewModel.makeSnapshot(from: container.records)
    }

    var body: some View {
        let current = snapshot

        ScrollView {
            VStack(spacing: AppTheme.sectionSpacing) {
                netPositionHeroCard(summary: current.summary)

                if container.records.isEmpty {
                    EmptyStateView(
                        title: "No IOUs Tracked Yet",
                        message: "Add money you lent, borrowed, or split to see live balances and repayment charts.",
                        actionTitle: "Add Your First IOU"
                    ) {
                        coordinator.selectedTab = .add
                    }
                    .background(AppTheme.cardBackground)
                    .clipShape(RoundedRectangle(cornerRadius: AppTheme.cardCornerRadius, style: .continuous))
                } else {
                    metricsGrid(summary: current.summary)

                    statusHighlightsRow(summary: current.summary)

                    LendingBorrowingChartCard(summary: current.summary)

                    RepaymentProgressCard(summary: current.summary)

                    if !current.overdueRecords.isEmpty {
                        overdueSection(records: current.overdueRecords)
                    }

                    if !current.summary.recentActivity.isEmpty {
                        recentSettlementActivitySection(summary: current.summary)
                    }

                    recentTransactionsSection(records: current.recentTransactions)
                }
            }
            .padding(.horizontal, AppTheme.horizontalPadding)
            .padding(.vertical, 14)
        }
        .background(AppTheme.background)
        .navigationTitle("IOU Dashboard")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    coordinator.selectedTab = .add
                } label: {
                    Image(systemName: "plus.circle.fill")
                        .font(.title3)
                        .foregroundStyle(AppTheme.primaryBlue)
                }
                .accessibilityLabel("Add Record")
            }
        }
        .navigationDestination(for: UUID.self) { recordId in
            RecordDetailView(recordId: recordId)
        }
    }

    // MARK: - Hero Card

    private func netPositionHeroCard(summary: DashboardSummary) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("NET FINANCIAL POSITION")
                        .font(.caption2.weight(.bold))
                        .tracking(1.1)
                        .foregroundStyle(Color.white.opacity(0.68))

                    CurrencyText(
                        amount: summary.netPosition,
                        font: .system(size: 32, weight: .bold, design: .rounded),
                        color: .white,
                        showPlusPrefix: true
                    )
                }

                Spacer()

                statusPillForNetPosition(summary: summary)
            }

            Divider()
                .overlay(Color.white.opacity(0.14))

            HStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("To Receive")
                        .font(.caption2)
                        .foregroundStyle(Color.white.opacity(0.68))
                    CurrencyText(
                        amount: summary.outstandingReceivables,
                        font: .subheadline.weight(.semibold),
                        color: AppTheme.mint
                    )
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 2) {
                    Text("To Pay")
                        .font(.caption2)
                        .foregroundStyle(Color.white.opacity(0.68))
                    CurrencyText(
                        amount: summary.outstandingPayables,
                        font: .subheadline.weight(.semibold),
                        color: AppTheme.danger
                    )
                }
            }
        }
        .padding(20)
        .background(
            LinearGradient(
                colors: [AppTheme.navy, AppTheme.darkCard],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .stroke(AppTheme.primaryBlue.opacity(0.35), lineWidth: 1)
        )
    }

    private func statusPillForNetPosition(summary: DashboardSummary) -> some View {
        let isPositive = summary.netPosition >= .zero
        return Label(
            isPositive ? "Net Owed to You" : "Net You Owe",
            systemImage: isPositive ? "arrow.up.right" : "arrow.down.left"
        )
        .font(.caption2.weight(.semibold))
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .foregroundStyle(isPositive ? AppTheme.mint : AppTheme.danger)
        .background((isPositive ? AppTheme.mint : AppTheme.danger).opacity(0.18))
        .clipShape(Capsule())
    }

    // MARK: - Metrics Grid

    private func metricsGrid(summary: DashboardSummary) -> some View {
        LazyVGrid(columns: gridColumns, spacing: 12) {
            MetricCardView(
                title: "Total Lent",
                amount: summary.totalLent,
                subtitle: "Includes split bills",
                systemImage: "arrow.up.right.circle.fill",
                accentColor: AppTheme.mint
            )

            MetricCardView(
                title: "Total Borrowed",
                amount: summary.totalBorrowed,
                subtitle: "Principal borrowed",
                systemImage: "arrow.down.left.circle.fill",
                accentColor: AppTheme.danger
            )

            MetricCardView(
                title: "Receivables Due",
                amount: summary.outstandingReceivables,
                subtitle: "Outstanding inflow",
                systemImage: "tray.and.arrow.down.fill",
                accentColor: AppTheme.primaryBlue
            )

            MetricCardView(
                title: "Payables Due",
                amount: summary.outstandingPayables,
                subtitle: "Remaining to pay",
                systemImage: "tray.and.arrow.up.fill",
                accentColor: AppTheme.warning
            )
        }
    }

    private func statusHighlightsRow(summary: DashboardSummary) -> some View {
        HStack(spacing: 12) {
            Button {
                coordinator.openRecords(filter: .pending)
            } label: {
                MetricCardView(
                    title: "Active IOUs",
                    countText: "\(summary.activeIOUCount)",
                    subtitle: "\(summary.settledIOUCount) settled",
                    systemImage: "doc.text.fill",
                    accentColor: AppTheme.primaryBlue
                )
            }
            .buttonStyle(.plain)

            Button {
                coordinator.openRecords(filter: .overdue)
            } label: {
                MetricCardView(
                    title: "Overdue",
                    countText: "\(summary.overdueCount)",
                    subtitle: summary.overdueCount == 0 ? "All on track" : "Needs attention",
                    systemImage: "exclamationmark.triangle.fill",
                    accentColor: summary.overdueCount > 0 ? AppTheme.danger : AppTheme.mint
                )
            }
            .buttonStyle(.plain)
        }
    }

    // MARK: - Overdue Alerts

    private func overdueSection(records: [IOURecord]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label("Overdue Reminders", systemImage: "exclamationmark.triangle.fill")
                    .font(.headline)
                    .foregroundStyle(AppTheme.danger)

                Spacer()

                Button("View All") {
                    coordinator.openRecords(filter: .overdue)
                }
                .font(.caption.weight(.semibold))
                .foregroundStyle(AppTheme.primaryBlue)
            }

            ForEach(records.prefix(3)) { record in
                NavigationLink(value: record.id) {
                    TransactionRowView(record: record)
                }
                .buttonStyle(.plain)
            }
        }
    }

    // MARK: - Recent Settlement Activity

    private func recentSettlementActivitySection(summary: DashboardSummary) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Recent Settlement Activity")
                .font(.headline)
                .foregroundStyle(AppTheme.textPrimary)

            VStack(spacing: 0) {
                ForEach(Array(summary.recentActivity.enumerated()), id: \.element.id) { index, activity in
                    NavigationLink(value: activity.recordId) {
                        HStack(spacing: 12) {
                            Image(systemName: activity.resultedInFullSettlement ? "checkmark.seal.fill" : "banknote.fill")
                                .font(.body.weight(.semibold))
                                .foregroundStyle(activity.resultedInFullSettlement ? AppTheme.mint : AppTheme.primaryBlue)
                                .frame(width: 34, height: 34)
                                .background((activity.resultedInFullSettlement ? AppTheme.mint : AppTheme.primaryBlue).opacity(0.14))
                                .clipShape(Circle())

                            VStack(alignment: .leading, spacing: 2) {
                                Text(activity.personName)
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(AppTheme.textPrimary)

                                Text(activity.resultedInFullSettlement ? "Settled in full • \(activity.date.formattedShort)" : "Partial repayment • \(activity.date.formattedShort)")
                                    .font(.caption)
                                    .foregroundStyle(AppTheme.textSecondary)
                            }

                            Spacer()

                            CurrencyText(
                                amount: activity.amount,
                                font: .subheadline.weight(.bold),
                                color: activity.resultedInFullSettlement ? AppTheme.mint : AppTheme.textPrimary
                            )
                        }
                        .padding(.vertical, 10)
                        .padding(.horizontal, 14)
                    }
                    .buttonStyle(.plain)

                    if index < summary.recentActivity.count - 1 {
                        Divider()
                            .padding(.leading, 60)
                    }
                }
            }
            .background(AppTheme.cardBackground)
            .clipShape(RoundedRectangle(cornerRadius: AppTheme.cardCornerRadius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: AppTheme.cardCornerRadius, style: .continuous)
                    .stroke(AppTheme.border.opacity(0.65), lineWidth: 1)
            )
        }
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
                    coordinator.openRecords(filter: .all)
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
