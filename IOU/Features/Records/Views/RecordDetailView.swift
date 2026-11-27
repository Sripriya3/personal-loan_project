import SwiftUI

/// Detailed view of a single IOU record including repayment history, progress, reminder sharing, edit, and delete.
struct RecordDetailView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(DependencyContainer.self) private var container
    @State private var viewModel = RecordDetailViewModel()

    let recordId: UUID

    private var record: IOURecord? {
        _ = container.dataVersion
        return container.record(with: recordId)
    }

    var body: some View {
        Group {
            if let record {
                detailContent(for: record)
            } else {
                EmptyStateView(
                    title: "Record Removed",
                    message: "This IOU record is no longer available."
                )
                .background(AppTheme.background)
            }
        }
        .navigationTitle("IOU Details")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func detailContent(for record: IOURecord) -> some View {
        let typeColor = AppTheme.color(for: record.transactionType)
        let currentStatus = record.paymentStatus
        let overdueDays = record.overdueDays()

        return ScrollView {
            VStack(spacing: AppTheme.sectionSpacing) {
                // Summary Card
                VStack(alignment: .leading, spacing: 16) {
                    HStack(alignment: .top) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(record.personName)
                                .font(.title2.bold())
                                .foregroundStyle(AppTheme.textPrimary)

                            Label(record.transactionType.displayName, systemImage: record.transactionType.systemImage)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(typeColor)
                        }

                        Spacer()

                        StatusBadgeView(paymentStatus: currentStatus, overdueDays: overdueDays)
                    }

                    Divider()

                    HStack(spacing: 12) {
                        amountColumn(title: "Original", amount: record.amount, color: AppTheme.textPrimary)
                        Spacer()
                        amountColumn(title: "Repaid", amount: record.totalRepaid, color: AppTheme.emerald)
                        Spacer()
                        amountColumn(
                            title: "Outstanding",
                            amount: record.outstandingAmount,
                            color: record.outstandingAmount == .zero ? AppTheme.emerald : AppTheme.primaryBlue
                        )
                    }

                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text("Repayment Progress")
                                .font(.caption.weight(.medium))
                                .foregroundStyle(AppTheme.textSecondary)
                            Spacer()
                            Text("\(Int((record.repaymentProgress * 100).rounded()))%")
                                .font(.caption.weight(.bold))
                                .foregroundStyle(typeColor)
                                .monospacedDigit()
                        }

                        ProgressBarView(progress: record.repaymentProgress, tint: typeColor, height: 10)
                    }
                }
                .padding(18)
                .background(AppTheme.cardBackground)
                .clipShape(RoundedRectangle(cornerRadius: AppTheme.cardCornerRadius, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: AppTheme.cardCornerRadius, style: .continuous)
                        .stroke(AppTheme.border.opacity(0.65), lineWidth: 1)
                )

                // Action Buttons
                HStack(spacing: 12) {
                    if record.settlementStatus != .settled {
                        Button {
                            viewModel.showAddRepaymentSheet = true
                        } label: {
                            Label("Add Repayment", systemImage: "plus.circle.fill")
                                .font(.subheadline.weight(.semibold))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 13)
                                .background(AppTheme.primaryBlue)
                                .foregroundStyle(.white)
                                .clipShape(RoundedRectangle(cornerRadius: AppTheme.smallCornerRadius, style: .continuous))
                        }
                    } else {
                        Label("Settled in Full", systemImage: "checkmark.seal.fill")
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 13)
                            .background(AppTheme.emerald.opacity(0.16))
                            .foregroundStyle(AppTheme.emerald)
                            .clipShape(RoundedRectangle(cornerRadius: AppTheme.smallCornerRadius, style: .continuous))
                    }

                    Button {
                        viewModel.showEditSheet = true
                    } label: {
                        Label("Edit", systemImage: "pencil")
                            .font(.subheadline.weight(.semibold))
                            .padding(.horizontal, 18)
                            .padding(.vertical, 13)
                            .background(AppTheme.cardBackground)
                            .foregroundStyle(AppTheme.textPrimary)
                            .clipShape(RoundedRectangle(cornerRadius: AppTheme.smallCornerRadius, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: AppTheme.smallCornerRadius, style: .continuous)
                                    .stroke(AppTheme.border, lineWidth: 1)
                            )
                    }
                }

                // Optional explicit reminder sharing for unsettled transactions
                if record.settlementStatus != .settled {
                    ShareLink(item: NotificationService.shareableReminderText(for: record)) {
                        Label("Share Payment Reminder", systemImage: "square.and.arrow.up")
                            .font(.subheadline.weight(.medium))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(AppTheme.secondaryCardBackground)
                            .foregroundStyle(AppTheme.primaryBlue)
                            .clipShape(RoundedRectangle(cornerRadius: AppTheme.smallCornerRadius, style: .continuous))
                    }
                }

                // Metadata Card
                VStack(alignment: .leading, spacing: 12) {
                    Text("Transaction Info")
                        .font(.headline)
                        .foregroundStyle(AppTheme.textPrimary)

                    metadataRow(label: "Category", value: record.category)
                    metadataRow(label: "Frequency", value: record.paymentFrequency.displayName)
                    metadataRow(label: "Transaction Date", value: record.transactionDate.formattedMedium)
                    metadataRow(
                        label: "Due Date",
                        value: record.dueDate.formattedMedium,
                        valueColor: currentStatus == .overdue ? AppTheme.danger : AppTheme.textPrimary
                    )

                    if overdueDays > 0 {
                        metadataRow(
                            label: "Overdue Duration",
                            value: "\(overdueDays) \(overdueDays == 1 ? "day" : "days")",
                            valueColor: AppTheme.danger
                        )
                    }

                    if !record.recordDescription.isEmpty {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Description")
                                .font(.caption.weight(.medium))
                                .foregroundStyle(AppTheme.textSecondary)
                            Text(record.recordDescription)
                                .font(.subheadline)
                                .foregroundStyle(AppTheme.textPrimary)
                        }
                    }

                    if !record.notes.isEmpty {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Notes")
                                .font(.caption.weight(.medium))
                                .foregroundStyle(AppTheme.textSecondary)
                            Text(record.notes)
                                .font(.subheadline)
                                .foregroundStyle(AppTheme.textPrimary)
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

                // Repayment History
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text("Repayment History")
                            .font(.headline)
                            .foregroundStyle(AppTheme.textPrimary)

                        Spacer()

                        Text("\(record.repayments.count) entries")
                            .font(.caption)
                            .foregroundStyle(AppTheme.textSecondary)
                    }

                    if record.sortedRepayments.isEmpty {
                        Text("No repayments recorded yet.")
                            .font(.subheadline)
                            .foregroundStyle(AppTheme.textSecondary)
                            .padding(.vertical, 8)
                    } else {
                        ForEach(record.sortedRepayments) { repayment in
                            HStack(alignment: .top, spacing: 12) {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundStyle(AppTheme.emerald)
                                    .padding(.top, 2)

                                VStack(alignment: .leading, spacing: 3) {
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
                            .background(AppTheme.secondaryCardBackground)
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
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

                // Delete Button
                Button(role: .destructive) {
                    viewModel.showDeleteConfirmation = true
                } label: {
                    Label("Delete IOU Record", systemImage: "trash.fill")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(AppTheme.danger.opacity(0.12))
                        .foregroundStyle(AppTheme.danger)
                        .clipShape(RoundedRectangle(cornerRadius: AppTheme.smallCornerRadius, style: .continuous))
                }
            }
            .padding(.horizontal, AppTheme.horizontalPadding)
            .padding(.vertical, 16)
        }
        .background(AppTheme.background)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Edit") {
                    viewModel.showEditSheet = true
                }
            }
        }
        .sheet(isPresented: $viewModel.showEditSheet) {
            EditRecordView(record: record)
        }
        .sheet(isPresented: $viewModel.showAddRepaymentSheet) {
            AddRepaymentView(record: record)
        }
        .confirmationDialog(
            "Delete IOU Record?",
            isPresented: $viewModel.showDeleteConfirmation,
            titleVisibility: .visible
        ) {
            Button("Delete Record", role: .destructive) {
                if viewModel.deleteRecord(record, container: container) {
                    dismiss()
                }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text(
                "\(record.personName) • \(record.transactionType.displayName) • \(record.amount.formattedCurrency()) (Outstanding: \(record.outstandingAmount.formattedCurrency())). This action cannot be undone."
            )
        }
        .alert("Error", isPresented: Binding(
            get: { viewModel.errorMessage != nil },
            set: { if !$0 { viewModel.errorMessage = nil } }
        )) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(viewModel.errorMessage ?? "")
        }
    }

    private func amountColumn(title: String, amount: Decimal, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption)
                .foregroundStyle(AppTheme.textSecondary)
            CurrencyText(amount: amount, font: .headline.weight(.bold), color: color)
        }
    }

    private func metadataRow(label: String, value: String, valueColor: Color = AppTheme.textPrimary) -> some View {
        HStack {
            Text(label)
                .font(.subheadline)
                .foregroundStyle(AppTheme.textSecondary)
            Spacer()
            Text(value)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(valueColor)
        }
    }
}
