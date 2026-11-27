import SwiftUI

/// Searchable, filterable, and sortable list of all IOU records.
struct RecordsListView: View {
    @Environment(DependencyContainer.self) private var container
    @Environment(AppCoordinator.self) private var coordinator
    @State private var viewModel = RecordsViewModel()
    @State private var recordPendingDeletion: IOURecord?

    private var displayedRecords: [IOURecord] {
        _ = container.dataVersion
        return viewModel.filteredRecords(from: container.records)
    }

    var body: some View {
        VStack(spacing: 0) {
            filterStrip

            if container.records.isEmpty {
                ScrollView {
                    EmptyStateView(
                        title: "No Records Yet",
                        message: "Track loans you gave, money you borrowed, or shared split bills in one place.",
                        actionTitle: "Create IOU"
                    ) {
                        coordinator.selectedTab = .add
                    }
                    .padding(.top, 36)
                }
            } else if displayedRecords.isEmpty {
                ScrollView {
                    EmptyStateView(
                        title: "No Matching Records",
                        message: "Try clearing your search or choosing a different filter.",
                        actionTitle: "Reset Filters"
                    ) {
                        viewModel.resetFilters()
                    }
                    .padding(.top, 36)
                }
            } else {
                ScrollView {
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
                    .padding(.horizontal, AppTheme.horizontalPadding)
                    .padding(.vertical, 12)
                }
            }
        }
        .background(AppTheme.background)
        .navigationTitle("Records")
        .searchable(
            text: $viewModel.searchText,
            placement: .navigationBarDrawer(displayMode: .always),
            prompt: "Search by person or description"
        )
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                sortMenu
            }
        }
        .navigationDestination(for: UUID.self) { recordId in
            RecordDetailView(recordId: recordId)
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
            applyPendingFilterIfNeeded()
        }
        .onChange(of: coordinator.pendingRecordsFilter) { _, _ in
            applyPendingFilterIfNeeded()
        }
    }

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

    private func applyPendingFilterIfNeeded() {
        if let pending = coordinator.pendingRecordsFilter {
            viewModel.selectedFilter = pending
            coordinator.pendingRecordsFilter = nil
        }
    }

    private func deleteRecord(_ record: IOURecord) {
        let id = record.id
        try? container.persistenceService.deleteRecord(record)
        container.cancelNotifications(for: id)
        container.refreshRecords()
        recordPendingDeletion = nil
    }
}
