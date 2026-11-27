import SwiftUI

/// Transaction creation form with validation and permanent SwiftData persistence.
struct AddRecordView: View {
    @Environment(DependencyContainer.self) private var container
    @Environment(AppCoordinator.self) private var coordinator

    @AppStorage(AppConstants.StorageKeys.selectedCurrencyCode)
    private var currencyCode: String = SupportedCurrency.inr.rawValue

    @State private var viewModel = AddRecordViewModel()
    @FocusState private var focusedField: Field?

    private enum Field: Hashable {
        case personName, amount, description, notes
    }

    private var activeSymbol: String {
        (SupportedCurrency(rawValue: currencyCode) ?? .inr).symbol
    }

    var body: some View {
        Form {
            Section("Transaction Type") {
                Picker("Type", selection: $viewModel.transactionType) {
                    ForEach(TransactionType.allCases) { type in
                        Text(type.displayName).tag(type)
                    }
                }
                .pickerStyle(.segmented)
            }

            Section("Counterparty & Amount") {
                TextField("Person Name", text: $viewModel.personName)
                    .textContentType(.name)
                    .focused($focusedField, equals: .personName)

                HStack(spacing: 8) {
                    Text(activeSymbol)
                        .font(.headline.weight(.semibold))
                        .foregroundStyle(AppTheme.primaryBlue)

                    TextField("0.00", text: $viewModel.amountText)
                        .keyboardType(.decimalPad)
                        .font(.title3.weight(.semibold).monospacedDigit())
                        .focused($focusedField, equals: .amount)
                        .onChange(of: viewModel.amountText) { _, newValue in
                            let normalized = Decimal.normalizeNumericInput(newValue)
                            if normalized != newValue {
                                viewModel.amountText = normalized
                            }
                        }
                }
            }

            Section("Schedule") {
                DatePicker("Transaction Date", selection: $viewModel.transactionDate, displayedComponents: .date)
                DatePicker("Due Date", selection: $viewModel.dueDate, displayedComponents: .date)
            }

            Section("Details") {
                Picker("Category", selection: $viewModel.category) {
                    ForEach(AppConstants.categories, id: \.self) { category in
                        Text(category).tag(category)
                    }
                }

                TextField("Description (e.g., Dinner split, Rent advance)", text: $viewModel.recordDescription)
                    .focused($focusedField, equals: .description)

                TextField("Context Notes (optional)", text: $viewModel.notes, axis: .vertical)
                    .lineLimit(3...6)
                    .focused($focusedField, equals: .notes)
            }

            if let error = displayedValidationMessage {
                Section {
                    Label(error, systemImage: "exclamationmark.triangle.fill")
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.danger)
                }
            }

            Section {
                Button {
                    focusedField = nil
                    if let created = viewModel.submit(container: container) {
                        coordinator.didCreateRecord(created.id)
                    }
                } label: {
                    HStack {
                        Spacer()
                        Label("Save IOU Record", systemImage: "checkmark.circle.fill")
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
        .scrollContentBackground(.hidden)
        .background(AppTheme.background)
        .navigationTitle("Add IOU")
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button("Reset") {
                    focusedField = nil
                    viewModel.resetForm()
                }
                .font(.subheadline)
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button("Save") {
                    focusedField = nil
                    if let created = viewModel.submit(container: container) {
                        coordinator.didCreateRecord(created.id)
                    }
                }
                .fontWeight(.semibold)
                .disabled(viewModel.isSubmitting)
            }
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Done") {
                    focusedField = nil
                }
            }
        }
    }

    private var displayedValidationMessage: String? {
        if let validationError = viewModel.validationError, viewModel.hasAttemptedSubmit {
            return viewModel.liveValidationMessage ?? validationError
        }
        if viewModel.dueDate < Calendar.current.startOfDay(for: viewModel.transactionDate) {
            return "Due date cannot precede the transaction date."
        }
        return nil
    }
}
