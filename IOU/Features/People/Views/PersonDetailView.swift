import SwiftUI

/// Detailed individual financial profile showing person-wise debt allocation, loans, and repayment history.
struct PersonDetailView: View {
    @Environment(DependencyContainer.self) private var container
    @Environment(AppCoordinator.self) private var coordinator
    @State private var viewModel = PeopleViewModel()

    let normalizedPersonKey: String

    private var summary: PersonFinancialSummary? {
        _ = container.dataVersion
        return viewModel.personSummary(for: normalizedPersonKey, in: container)
    }

    var body: some View {
        Group {
            if let summary {
                detailContent(summary)
            } else {
                EmptyStateView(
                    title: "Person Not Found",
                    message: "No records or profile exist for this person."
                )
                .background(AppTheme.background)
            }
        }
        .navigationTitle(summary?.name ?? "Person Profile")
        .navigationBarTitleDisplayMode(.inline)
        .navigationDestination(for: UUID.self) { recordId in
            RecordDetailView(recordId: recordId)
        }
    }

    private func detailContent(_ person: PersonFinancialSummary) -> some View {
        ScrollView {
            VStack(spacing: AppTheme.sectionSpacing) {
                // Header Profile Card
                VStack(spacing: 14) {
                    HStack(spacing: 14) {
                        Text(person.initials)
                            .font(.title2.weight(.bold))
                            .foregroundStyle(.white)
                            .frame(width: 58, height: 58)
                            .background(Color(hex: person.avatarColorHex))
                            .clipShape(Circle())

                        VStack(alignment: .leading, spacing: 4) {
                            Text(person.name)
                                .font(.title3.weight(.bold))
                                .foregroundStyle(AppTheme.textPrimary)

                            if !person.contactNote.isEmpty {
                                Text(person.contactNote)
                                    .font(.caption)
                                    .foregroundStyle(AppTheme.textSecondary)
                            }

                            HStack(spacing: 8) {
                                Label("\(person.activeLoanCount) active", systemImage: "doc.text")
                                if person.overdueCount > 0 {
                                    Label("\(person.overdueCount) overdue", systemImage: "exclamationmark.triangle.fill")
                                        .foregroundStyle(AppTheme.danger)
                                }
                            }
                            .font(.caption)
                            .foregroundStyle(AppTheme.textSecondary)
                        }

                        Spacer()
                    }

                    Divider()

                    LazyVGrid(columns: [
                        GridItem(.flexible(), spacing: 10),
                        GridItem(.flexible(), spacing: 10)
                    ], spacing: 10) {
                        statTile(title: "Total Lent", amount: person.totalLent, color: AppTheme.emerald)
                        statTile(title: "Total Borrowed", amount: person.totalBorrowed, color: AppTheme.danger)
                        statTile(title: "Amount Repaid", amount: person.amountRepaid, color: AppTheme.primaryBlue)
                        statTile(
                            title: "Remaining Balance",
                            amount: person.remainingNetBalance,
                            color: person.remainingNetBalance >= .zero ? AppTheme.emerald : AppTheme.danger,
                            showPlus: true
                        )
                    }

                    if let nextDue = person.nextDueDate {
                        HStack {
                            Label("Next Due Date", systemImage: "calendar")
                                .font(.caption)
                                .foregroundStyle(AppTheme.textSecondary)
                            Spacer()
                            Text(nextDue.formattedMedium)
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(AppTheme.textPrimary)
                        }
                        .padding(.top, 2)
                    }
                }
                .padding(16)
                .background(AppTheme.cardBackground)
                .clipShape(RoundedRectangle(cornerRadius: AppTheme.cardCornerRadius, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: AppTheme.cardCornerRadius, style: .continuous)
                        .stroke(AppTheme.border.opacity(0.65), lineWidth: 1)
                )

                // Quick Actions for this Person
                HStack(spacing: 12) {
                    Button {
                        coordinator.presentAddRecord(type: .lent, personName: person.name)
                    } label: {
                        Label("Lend to \(person.name)", systemImage: "arrow.up.right.circle.fill")
                            .font(.caption.weight(.semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(AppTheme.emerald.opacity(0.15))
                            .foregroundStyle(AppTheme.emerald)
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }

                    Button {
                        coordinator.presentAddRecord(type: .borrowed, personName: person.name)
                    } label: {
                        Label("Borrow from \(person.name)", systemImage: "arrow.down.left.circle.fill")
                            .font(.caption.weight(.semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(AppTheme.danger.opacity(0.14))
                            .foregroundStyle(AppTheme.danger)
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }
                }

                // Associated Loans
                VStack(alignment: .leading, spacing: 10) {
                    Text("Loans & IOUs (\(person.records.count))")
                        .font(.headline)
                        .foregroundStyle(AppTheme.textPrimary)

                    if person.records.isEmpty {
                        Text("No transactions recorded with \(person.name) yet.")
                            .font(.subheadline)
                            .foregroundStyle(AppTheme.textSecondary)
                            .padding(14)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(AppTheme.cardBackground)
                            .clipShape(RoundedRectangle(cornerRadius: AppTheme.cardCornerRadius, style: .continuous))
                    } else {
                        ForEach(person.records) { record in
                            NavigationLink(value: record.id) {
                                TransactionRowView(record: record)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                // Payment History
                VStack(alignment: .leading, spacing: 10) {
                    Text("Payment History (\(person.paymentHistory.count))")
                        .font(.headline)
                        .foregroundStyle(AppTheme.textPrimary)

                    if person.paymentHistory.isEmpty {
                        Text("No repayments recorded for \(person.name) yet.")
                            .font(.subheadline)
                            .foregroundStyle(AppTheme.textSecondary)
                            .padding(14)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(AppTheme.cardBackground)
                            .clipShape(RoundedRectangle(cornerRadius: AppTheme.cardCornerRadius, style: .continuous))
                    } else {
                        VStack(spacing: 0) {
                            ForEach(Array(person.paymentHistory.enumerated()), id: \.element.id) { idx, repayment in
                                HStack {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(repayment.repaymentDate.formattedMedium)
                                            .font(.subheadline.weight(.semibold))
                                            .foregroundStyle(AppTheme.textPrimary)
                                        if !repayment.notes.isEmpty {
                                            Text(repayment.notes)
                                                .font(.caption)
                                                .foregroundStyle(AppTheme.textSecondary)
                                        }
                                    }
                                    Spacer()
                                    CurrencyText(
                                        amount: repayment.amount,
                                        font: .subheadline.weight(.bold),
                                        color: AppTheme.emerald
                                    )
                                }
                                .padding(12)

                                if idx < person.paymentHistory.count - 1 {
                                    Divider()
                                }
                            }
                        }
                        .background(AppTheme.cardBackground)
                        .clipShape(RoundedRectangle(cornerRadius: AppTheme.cardCornerRadius, style: .continuous))
                    }
                }
            }
            .padding(.horizontal, AppTheme.horizontalPadding)
            .padding(.vertical, 14)
        }
        .background(AppTheme.background)
    }

    private func statTile(title: String, amount: Decimal, color: Color, showPlus: Bool = false) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption2)
                .foregroundStyle(AppTheme.textSecondary)
            CurrencyText(
                amount: amount,
                font: .subheadline.weight(.bold),
                color: color,
                showPlusPrefix: showPlus
            )
            .minimumScaleFactor(0.75)
            .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
        .background(AppTheme.secondaryCardBackground)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}
