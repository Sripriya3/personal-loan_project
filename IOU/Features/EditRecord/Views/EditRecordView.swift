import SwiftUI

/// Modal edit screen preserving existing repayment history and preventing reductions below repaid total.
struct EditRecordView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(DependencyContainer.self) private var container

    @AppStorage(AppConstants.StorageKeys.selectedCurrencyCode)
    private var currencyCode: String = SupportedCurrency.inr.rawValue

    @State private var viewModel: EditRecordViewModel

    init(record: IOURecord) {
        _viewModel = State(initialValue: EditRecordViewModel(record: record))
    }

    private var activeSymbol: String {
        (SupportedCurrency(rawValue: currencyCode) ?? .inr).symbol
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Counterparty & Amount") {
                    TextField("Person Name", text: $viewModel.personName)

                    HStack(spacing: 8) {
                        Text(activeSymbol)
                            .font(.headline.weight(.semibold))
                            .foregroundStyle(AppTheme.primaryBlue)

                        TextField("Amount", text: $viewModel.amountText)
                            .keyboardType(.decimalPad)
                            .font(.title3.weight(.semibold).monospacedDigit())
                            .onChange(of: viewModel.amountText) { _, newValue in
                                let normalized = Decimal.normalizeNumericInput(newValue)
                                if normalized != newValue {
                                    viewModel.amountText = normalized
                                }
                            }
                    }

                    if viewModel.record.totalRepaid > .zero {
                        Text("Minimum allowed amount: \(viewModel.record.totalRepaid.formattedCurrency()) already repaid.")
                            .font(.caption)
                            .foregroundStyle(AppTheme.textSecondary)
                    }
                }

                Section("Schedule & Frequency") {
                    HStack {
                        Text("Transaction Date")
                            .foregroundStyle(AppTheme.textSecondary)
                        Spacer()
                        Text(viewModel.record.transactionDate.formattedMedium)
                            .foregroundStyle(AppTheme.textPrimary)
                    }

                    DatePicker("Due Date", selection: $viewModel.dueDate, displayedComponents: .date)

                    Picker("Payment Frequency", selection: $viewModel.paymentFrequency) {
                        ForEach(PaymentFrequency.allCases) { frequency in
                            Text(frequency.displayName).tag(frequency)
                        }
                    }
                }

                Section("Details") {
                    Picker("Category", selection: $viewModel.category) {
                        ForEach(AppConstants.categories, id: \.self) { category in
                            Text(category).tag(category)
                        }
                    }

                    TextField("Description", text: $viewModel.recordDescription)

                    TextField("Notes", text: $viewModel.notes, axis: .vertical)
                        .lineLimit(3...6)
                }

                if let error = viewModel.hasAttemptedSubmit ? viewModel.liveValidationMessage : nil {
                    Section {
                        Label(error, systemImage: "exclamationmark.triangle.fill")
                            .font(.subheadline)
                            .foregroundStyle(AppTheme.danger)
                    }
                }
            }
            .navigationTitle("Edit IOU")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        if viewModel.save(container: container) {
                            dismiss()
                        }
                    }
                    .fontWeight(.semibold)
                }
            }
        }
    }
}
