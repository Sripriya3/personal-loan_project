import Charts
import SwiftUI

/// Detailed Transaction History & Analytics screen with date, person, amount, type, and status filters.
struct RecordsListView: View {
    @Environment(DependencyContainer.self) private var container
    @Environment(AppCoordinator.self) private var coordinator
    @State private var viewModel = RecordsViewModel()
    @State private var recordPendingDeletion: IOURecord?

    private var displayedRecords: [IOURecord] {
        _ = container.dataVersion
        return viewModel.filteredRecords(from: container.records)
    }

    private var analytics: TransactionAnalyticsSummary {
        _ = container.dataVersion
        return viewModel.analytics(from: container.records)
    }

    private var uniquePeopleNames: [String] {
        let names = Set(container.records.map { $0.personName.trimmingCharacters(in: .whitespacesAndNewlines) })
        return names.filter { !$0.isEmpty }.sorted()
    }

    var body: some View {
        VStack(spacing: 0) {
            filterStrip

            if container.records.isEmpty {
                ScrollView {
                    EmptyStateView(
                        title: "No Transactions Yet",
                        message: "Track loans you gave, money you borrowed, or shared split bills in one place.",
                        actionTitle: "Add Transaction"
                    ) {
                        coordinator.presentAddRecord(type: .lent)
                    }
                    .padding(.top, 36)
                }
            } else {
                ScrollView {
                    VStack(spacing: 14) {
                        analyticsCollapsibleCard

                        if displayedRecords.isEmpty {
                            EmptyStateView(
                                title: "No Matching Transactions",
                                message: "Try clearing your search or adjusting filters.",
                                actionTitle: "Reset Filters"
                            ) {
                                viewModel.resetFilters()
                            }
                            .padding(.top, 12)
                        } else {
                            LazyVStack(spacing: 12) {
                                ForEach(displayedRecords) { record in
                                    NavigationLink(value: record.id) {
                                        TransactionRowView(record: record)
                                    }
                                    .buttonStyle(.plain)
                                    .contextMenu {
                                        Button(role: .destructive) {
                                            recordPendingDeletion = record
                                        } label: {
                                            Label("Delete Record", systemImage: "trash")
                                        }
                                    }
                                }
                            }
                        }
                    }
                    .padding(.horizontal, AppTheme.horizontalPadding)
                    .padding(.vertical, 12)
                }
            }
        }
        .background(AppTheme.background)
        .navigationTitle("Transactions")
        .searchable(
            text: $viewModel.searchText,
            placement: .navigationBarDrawer(displayMode: .always),
            prompt: "Search person, description, or category"
        )
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button {
                    viewModel.showAdvancedFiltersSheet = true
                } label: {
                    Image(systemName: viewModel.hasActiveAdvancedFilters
                        ? "line.3.horizontal.decrease.circle.fill"
                        : "line.3.horizontal.decrease.circle")
                        .foregroundStyle(AppTheme.primaryBlue)
                }
                .accessibilityLabel("Advanced Filters")
            }

            ToolbarItemGroup(placement: .topBarTrailing) {
                sortMenu

                Button {
                    coordinator.presentAddRecord(type: .lent)
                } label: {
                    Image(systemName: "plus.circle.fill")
                        .foregroundStyle(AppTheme.primaryBlue)
                }
                .accessibilityLabel("Add Transaction")
            }
        }
        .navigationDestination(for: UUID.self) { recordId in
            RecordDetailView(recordId: recordId)
        }
        .sheet(isPresented: $viewModel.showAdvancedFiltersSheet) {
            advancedFiltersSheet
        }
        .confirmationDialog(
            "Delete IOU Record?",
            isPresented: Binding(
                get: { recordPendingDeletion != nil },
                set: { if !$0 { recordPendingDeletion = nil } }
            ),
            titleVisibility: .visible,
            presenting: recordPendingDeletion
        ) { record in
            Button("Delete \(record.personName)'s IOU", role: .destructive) {
                deleteRecord(record)
            }
            Button("Cancel", role: .cancel) {
                recordPendingDeletion = nil
            }
        } message: { record in
            Text(
                "\(record.transactionType.displayName) • \(record.amount.formattedCurrency()) • Due \(record.dueDate.formattedMedium). This permanently deletes the record and \(record.repayments.count) repayment entry(s)."
            )
        }
        .onAppear {
            applyPendingNavigationFilters()
        }
        .onChange(of: coordinator.pendingRecordsFilter) { _, _ in
            applyPendingNavigationFilters()
        }
    }

    // MARK: - Analytics Section

    private var analyticsCollapsibleCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Button {
                withAnimation(.easeInOut(duration: 0.2)) {
                    viewModel.showAnalyticsSection.toggle()
                }
            } label: {
                HStack {
                    Label("Analytics & Trends", systemImage: "chart.bar.xaxis")
                        .font(.headline)
                        .foregroundStyle(AppTheme.textPrimary)

                    Spacer()

                    Image(systemName: viewModel.showAnalyticsSection ? "chevron.up" : "chevron.down")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(AppTheme.textSecondary)
                }
            }
            .buttonStyle(.plain)

            if viewModel.showAnalyticsSection {
                LazyVGrid(columns: [
                    GridItem(.flexible(), spacing: 10),
                    GridItem(.flexible(), spacing: 10)
                ], spacing: 10) {
                    analyticsTile(title: "Total Lent", amount: analytics.totalLent, color: AppTheme.emerald)
                    analyticsTile(title: "Total Borrowed", amount: analytics.totalBorrowed, color: AppTheme.danger)
                    analyticsTile(title: "Total Recovered", amount: analytics.totalRecovered, color: AppTheme.primaryBlue)
                    analyticsTile(title: "Outstanding Debt", amount: analytics.totalOutstandingDebt, color: AppTheme.warning)
                }

                HStack(spacing: 12) {
                    Label("On-Time: \(Int(analytics.onTimePaymentPercentage.rounded()))%", systemImage: "clock.badge.checkmark.fill")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(AppTheme.emerald)

                    Spacer()

                    if analytics.overdueCount > 0 {
                        HStack(spacing: 4) {
                            Text("Overdue (\(analytics.overdueCount)):")
                            CurrencyText(amount: analytics.overdueAmount, font: .caption.weight(.bold), color: AppTheme.danger)
                        }
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(AppTheme.danger)
                    } else {
                        Text("0 Overdue")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(AppTheme.emerald)
                    }
                }

                if analytics.monthlyTrends.contains(where: { $0.totalRepaid > .zero }) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Monthly Repayment Trends")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(AppTheme.textSecondary)

                        Chart(analytics.monthlyTrends) { point in
                            BarMark(
                                x: .value("Month", point.monthLabel),
                                y: .value("Recovered", NSDecimalNumber(decimal: point.lentRepaid).doubleValue)
                            )
                            .foregroundStyle(AppTheme.emerald)
                            .cornerRadius(4)

                            BarMark(
                                x: .value("Month", point.monthLabel),
                                y: .value("Paid Back", NSDecimalNumber(decimal: point.borrowedRepaid).doubleValue)
                            )
                            .foregroundStyle(AppTheme.primaryBlue)
                            .cornerRadius(4)
                        }
                        .frame(height: 135)
                    }
                }
            }
        }
        .padding(14)
        .background(AppTheme.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: AppTheme.cardCornerRadius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: AppTheme.cardCornerRadius, style: .continuous)
                .stroke(AppTheme.border.opacity(0.65), lineWidth: 1)
        )
    }

    private func analyticsTile(title: String, amount: Decimal, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title)
                .font(.caption2)
                .foregroundStyle(AppTheme.textSecondary)
            CurrencyText(amount: amount, font: .subheadline.weight(.bold), color: color)
                .minimumScaleFactor(0.75)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
        .background(AppTheme.secondaryCardBackground)
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
    }

    // MARK: - Filter Strip & Sheets

    private var filterStrip: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(RecordFilter.allCases) { filter in
                    let isSelected = viewModel.selectedFilter == filter
                    let count = viewModel.count(for: filter, in: container.records)

                    Button {
                        withAnimation(.easeInOut(duration: 0.18)) {
                            viewModel.selectedFilter = filter
                        }
                    } label: {
                        HStack(spacing: 6) {
                            Text(filter.rawValue)
                                .font(.caption.weight(.semibold))

                            Text("\(count)")
                                .font(.caption2.weight(.bold))
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(isSelected ? Color.white.opacity(0.24) : AppTheme.secondaryCardBackground)
                                .clipShape(Capsule())
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .foregroundStyle(isSelected ? .white : AppTheme.textPrimary)
                        .background(isSelected ? AppTheme.primaryBlue : AppTheme.cardBackground)
                        .clipShape(Capsule())
                        .overlay(
                            Capsule()
                                .stroke(isSelected ? Color.clear : AppTheme.border, lineWidth: 1)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, AppTheme.horizontalPadding)
            .padding(.vertical, 10)
        }
        .background(AppTheme.background)
    }

    private var sortMenu: some View {
        Menu {
            Picker("Sort By", selection: $viewModel.selectedSort) {
                ForEach(RecordSortOption.allCases) { option in
                    Label(option.rawValue, systemImage: option.systemImage)
                        .tag(option)
                }
            }
        } label: {
            Label("Sort", systemImage: "arrow.up.arrow.down.circle")
                .foregroundStyle(AppTheme.primaryBlue)
        }
        .accessibilityLabel("Sort records")
    }

    private var advancedFiltersSheet: some View {
        NavigationStack {
            Form {
                Section("Filter by Person") {
                    Picker("Person", selection: Binding(
                        get: { viewModel.selectedPerson ?? "" },
                        set: { viewModel.selectedPerson = $0.isEmpty ? nil : $0 }
                    )) {
                        Text("All People").tag("")
                        ForEach(uniquePeopleNames, id: \.self) { name in
                            Text(name).tag(name)
                        }
                    }
                }

                Section("Filter by Date Range") {
                    Toggle("Enable Date Range", isOn: $viewModel.useDateRangeFilter)
                    if viewModel.useDateRangeFilter {
                        DatePicker("From", selection: $viewModel.startDate, displayedComponents: .date)
                        DatePicker("To", selection: $viewModel.endDate, displayedComponents: .date)
                    }
                }

                Section("Filter by Amount") {
                    TextField("Minimum Amount", text: $viewModel.minimumAmountText)
                        .keyboardType(.decimalPad)
                    TextField("Maximum Amount", text: $viewModel.maximumAmountText)
                        .keyboardType(.decimalPad)
                }

                Section {
                    Button("Reset All Filters", role: .destructive) {
                        viewModel.resetFilters()
                        viewModel.showAdvancedFiltersSheet = false
                    }
                }
            }
            .navigationTitle("Filter Transactions")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        viewModel.showAdvancedFiltersSheet = false
                    }
                }
            }
        }
    }

    private func applyPendingNavigationFilters() {
        if let pending = coordinator.pendingRecordsFilter {
            viewModel.selectedFilter = pending
            coordinator.pendingRecordsFilter = nil
        }
        if let person = coordinator.pendingPersonFilter {
            viewModel.selectedPerson = person
            coordinator.pendingPersonFilter = nil
        }
    }

    private func deleteRecord(_ record: IOURecord) {
        try? container.transactionService.deleteTransaction(record)
        container.refreshRecords()
        recordPendingDeletion = nil
    }
}
