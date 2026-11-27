import SwiftUI

/// Dedicated People & Debt Management screen displaying person-wise balances and filters.
struct PeopleListView: View {
    @Environment(DependencyContainer.self) private var container
    @Environment(AppCoordinator.self) private var coordinator
    @State private var viewModel = PeopleViewModel()

    private var allPeopleSummaries: [PersonFinancialSummary] {
        _ = container.dataVersion
        return viewModel.allSummaries(from: container)
    }

    private var displayedPeople: [PersonFinancialSummary] {
        PeopleManagementService.filterPeople(
            allPeopleSummaries,
            searchText: viewModel.searchText,
            filter: viewModel.selectedFilter
        )
    }

    var body: some View {
        VStack(spacing: 0) {
            filterStrip

            if allPeopleSummaries.isEmpty {
                ScrollView {
                    EmptyStateView(
                        title: "No People Added Yet",
                        message: "Add a person or record a loan to track person-wise balances, due dates, and repayment histories.",
                        actionTitle: "Add Person"
                    ) {
                        coordinator.showAddPersonSheet = true
                    }
                    .padding(.top, 36)
                }
            } else if displayedPeople.isEmpty {
                ScrollView {
                    EmptyStateView(
                        title: "No Matching People",
                        message: "Try adjusting your search or selecting another filter.",
                        actionTitle: "Show All People"
                    ) {
                        viewModel.searchText = ""
                        viewModel.selectedFilter = .all
                    }
                    .padding(.top, 36)
                }
            } else {
                ScrollView {
                    LazyVStack(spacing: 12) {
                        ForEach(displayedPeople) { person in
                            NavigationLink(value: person.name.lowercased()) {
                                personRowCard(person)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, AppTheme.horizontalPadding)
                    .padding(.vertical, 12)
                }
            }
        }
        .background(AppTheme.background)
        .navigationTitle("People")
        .searchable(
            text: $viewModel.searchText,
            placement: .navigationBarDrawer(displayMode: .always),
            prompt: "Search people"
        )
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    coordinator.showAddPersonSheet = true
                } label: {
                    Image(systemName: "person.badge.plus")
                        .foregroundStyle(AppTheme.primaryBlue)
                }
                .accessibilityLabel("Add Person")
            }
        }
        .navigationDestination(for: String.self) { normalizedKey in
            PersonDetailView(normalizedPersonKey: normalizedKey)
        }
    }

    private var filterStrip: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(PersonFilter.allCases) { filter in
                    let isSelected = viewModel.selectedFilter == filter
                    let count = viewModel.count(for: filter, in: allPeopleSummaries)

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

    private func personRowCard(_ person: PersonFinancialSummary) -> some View {
        let balanceColor: Color = person.remainingNetBalance > .zero
            ? AppTheme.emerald
            : (person.remainingNetBalance < .zero ? AppTheme.danger : AppTheme.textSecondary)

        return HStack(spacing: 12) {
            Text(person.initials)
                .font(.subheadline.weight(.bold))
                .foregroundStyle(.white)
                .frame(width: 46, height: 46)
                .background(Color(hex: person.avatarColorHex))
                .clipShape(Circle())

            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    Text(person.name)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(AppTheme.textPrimary)
                        .lineLimit(1)

                    if person.overdueCount > 0 {
                        Text("\(person.overdueCount) overdue")
                            .font(.caption2.weight(.semibold))
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(AppTheme.danger.opacity(0.14))
                            .foregroundStyle(AppTheme.danger)
                            .clipShape(Capsule())
                    }
                }

                HStack(spacing: 8) {
                    Text("\(person.activeLoanCount) active")
                    Text("•")
                    if let nextDue = person.nextDueDate {
                        Text("Next due \(nextDue.formattedShort)")
                    } else if person.isFullySettled {
                        Text("All settled")
                    } else {
                        Text("No loans yet")
                    }
                }
                .font(.caption)
                .foregroundStyle(AppTheme.textSecondary)
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 3) {
                CurrencyText(
                    amount: person.remainingNetBalance,
                    font: .subheadline.weight(.bold),
                    color: balanceColor,
                    showPlusPrefix: true
                )

                Text(balanceSubtitle(person))
                    .font(.caption2)
                    .foregroundStyle(AppTheme.textSecondary)
            }
        }
        .padding(14)
        .background(AppTheme.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: AppTheme.cardCornerRadius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: AppTheme.cardCornerRadius, style: .continuous)
                .stroke(person.overdueCount > 0 ? AppTheme.danger.opacity(0.45) : AppTheme.border.opacity(0.65), lineWidth: 1)
        )
    }

    private func balanceSubtitle(_ person: PersonFinancialSummary) -> String {
        if person.remainingNetBalance > .zero {
            return "Owes you"
        } else if person.remainingNetBalance < .zero {
            return "You owe"
        } else if person.isFullySettled {
            return "Settled"
        }
        return "Balanced"
    }
}
