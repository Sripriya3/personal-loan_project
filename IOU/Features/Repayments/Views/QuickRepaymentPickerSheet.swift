import SwiftUI

/// Quick Action picker allowing the user to select any unsettled IOU and record a repayment immediately.
struct QuickRepaymentPickerSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(DependencyContainer.self) private var container
    @State private var selectedRecord: IOURecord?

    private var unsettledRecords: [IOURecord] {
        _ = container.dataVersion
        return container.records
            .filter { $0.settlementStatus != .settled }
            .sorted { $0.dueDate < $1.dueDate }
    }

    var body: some View {
        NavigationStack {
            Group {
                if unsettledRecords.isEmpty {
                    EmptyStateView(
                        title: "No Active Balances",
                        message: "All your IOUs are fully settled. Great job!"
                    )
                } else {
                    List(unsettledRecords) { record in
                        Button {
                            selectedRecord = record
                        } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(record.personName)
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(AppTheme.textPrimary)

                                    Text("\(record.transactionType.displayName) • Due \(record.dueDate.formattedMedium)")
                                        .font(.caption)
                                        .foregroundStyle(record.isOverdue ? AppTheme.danger : AppTheme.textSecondary)
                                }

                                Spacer()

                                CurrencyText(
                                    amount: record.outstandingAmount,
                                    font: .subheadline.weight(.bold),
                                    color: AppTheme.primaryBlue
                                )
                            }
                            .padding(.vertical, 4)
                        }
                    }
                }
            }
            .navigationTitle("Select Loan to Repay")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
            }
            .sheet(item: $selectedRecord) { record in
                AddRepaymentView(record: record)
            }
        }
    }
}
