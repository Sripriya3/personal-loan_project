import SwiftUI

/// Sheet for logging partial or full repayments and earning on-time/settlement reward points.
struct AddRepaymentView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(DependencyContainer.self) private var container

    @AppStorage(AppConstants.StorageKeys.selectedCurrencyCode)
    private var currencyCode: String = SupportedCurrency.inr.rawValue

    @State private var viewModel: AddRepaymentViewModel

    init(record: IOURecord) {
        _viewModel = State(initialValue: AddRepaymentViewModel(record: record))
    }

    private var activeSymbol: String {
        (SupportedCurrency(rawValue: currencyCode) ?? .inr).symbol
    }

    private var isSelectedDateOnTime: Bool {
        RewardPointsService.isOnTime(repaymentDate: viewModel.repaymentDate, dueDate: viewModel.record.dueDate)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Outstanding Balance")
                                .font(.caption)
                                .foregroundStyle(AppTheme.textSecondary)
                            CurrencyText(
                                amount: viewModel.record.outstandingAmount,
                                font: .title2.weight(.bold),
                                color: AppTheme.primaryBlue
                            )
                        }
                        Spacer()
                        Text(viewModel.record.personName)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(AppTheme.textPrimary)
                    }
                    .padding(.vertical, 4)

                    HStack(spacing: 10) {
                        Button("50% Balance") {
                            viewModel.fillHalfOutstandingAmount()
                        }
                        .buttonStyle(.bordered)
                        .tint(AppTheme.primaryBlue)

                        Button("Full Settlement") {
                            viewModel.fillFullOutstandingAmount()
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(AppTheme.emerald)
                    }
                }

                Section("Repayment Entry") {
                    HStack(spacing: 8) {
                        Text(activeSymbol)
                            .font(.headline.weight(.semibold))
                            .foregroundStyle(AppTheme.emerald)

                        TextField("0.00", text: $viewModel.amountText)
                            .keyboardType(.decimalPad)
                            .font(.title3.weight(.semibold).monospacedDigit())
                            .onChange(of: viewModel.amountText) { _, newValue in
                                let normalized = Decimal.normalizeNumericInput(newValue)
                                if normalized != newValue {
                                    viewModel.amountText = normalized
                                }
                            }
                    }

                    DatePicker("Repayment Date", selection: $viewModel.repaymentDate, displayedComponents: .date)

                    TextField("Notes (e.g., UPI, Bank Transfer, Cash)", text: $viewModel.notes, axis: .vertical)
                        .lineLimit(2...4)
                }

                Section {
                    Label(
                        isSelectedDateOnTime
                            ? "On-time payment: Earn +10 pts (+20 on-time bonus, +30 if settled)"
                            : "Successful payment: Earn +10 pts (+30 if settled in full)",
                        systemImage: "sparkles"
                    )
                    .font(.caption)
                    .foregroundStyle(AppTheme.emerald)
                }

                if let error = displayedError {
                    Section {
                        Label(error, systemImage: "exclamationmark.triangle.fill")
                            .font(.subheadline)
                            .foregroundStyle(AppTheme.danger)
                    }
                }

                Section {
                    Button {
                        if viewModel.submit(container: container) {
                            dismiss()
                        }
                    } label: {
                        HStack {
                            Spacer()
                            Text("Confirm Repayment")
                                .font(.headline)
                            Spacer()
                        }
                        .padding(.vertical, 6)
                    }
                    .listRowBackground(AppTheme.primaryBlue)
                    .foregroundStyle(.white)
                    .disabled(viewModel.isSubmitting)
                }
            }
            .navigationTitle("Add Repayment")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
    }

    private var displayedError: String? {
        if viewModel.hasAttemptedSubmit {
            return viewModel.liveValidationMessage ?? viewModel.validationError
        }
        if let amount = viewModel.parsedAmount,
           amount.roundedCurrency > viewModel.record.outstandingAmount.roundedCurrency {
            return "Repayment cannot exceed \(viewModel.record.outstandingAmount.formattedCurrency())."
        }
        return nil
    }
}
