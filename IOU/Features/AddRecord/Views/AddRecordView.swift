import SwiftUI

/// Transaction creation form with validation, duplicate prevention, frequency, and SwiftData persistence.
struct AddRecordView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(DependencyContainer.self) private var container
    @Environment(AppCoordinator.self) private var coordinator

    @AppStorage(AppConstants.StorageKeys.selectedCurrencyCode)
    private var currencyCode: String = SupportedCurrency.inr.rawValue

    @State private var viewModel: AddRecordViewModel
    @FocusState private var focusedField: Field?

    var isPresentedAsSheet: Bool = false

    init(
        initialType: TransactionType = .lent,
        initialPersonName: String = "",
        isPresentedAsSheet: Bool = false
    ) {
        _viewModel = State(
            initialValue: AddRecordViewModel(
                initialType: initialType,
                initialPersonName: initialPersonName
            )
        )
        self.isPresentedAsSheet = isPresentedAsSheet
    }

    private enum Field: Hashable {
        case personName, amount, description, notes
    }

    private var activeSymbol: String {
        (SupportedCurrency(rawValue: currencyCode) ?? .inr).symbol
    }

    private var knownPeopleNames: [String] {
        let fromProfiles = container.people.map(\.name)
        let fromRecords = container.records.map(\.personName)
        var seen = Set<String>()
        var result: [String] = []
        for name in fromProfiles + fromRecords {
            let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
            let key = trimmed.lowercased()
            if !trimmed.isEmpty && !seen.contains(key) {
                seen.insert(key)
                result.append(trimmed)
            }
        }
        return Array(result.prefix(8))
    }

    var body: some View {
        NavigationStack {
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

                    if !knownPeopleNames.isEmpty {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(knownPeopleNames, id: \.self) { name in
                                    Button(name) {
                                        viewModel.personName = name
                                    }
                                    .font(.caption.weight(.medium))
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 5)
                                    .background(AppTheme.secondaryCardBackground)
                                    .foregroundStyle(AppTheme.textPrimary)
                                    .clipShape(Capsule())
                                }
                            }
                            .padding(.vertical, 2)
                        }
                    }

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

                Section("Schedule & Frequency") {
                    DatePicker("Transaction Date", selection: $viewModel.transactionDate, displayedComponents: .date)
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
                        performSave(allowDuplicate: false)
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
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    if isPresentedAsSheet {
                        Button("Cancel") { dismiss() }
                    } else {
                        Button("Reset") {
                            focusedField = nil
                            viewModel.resetForm()
                        }
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Save") {
                        performSave(allowDuplicate: false)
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
            .confirmationDialog(
                "Possible Duplicate Transaction",
                isPresented: $viewModel.showDuplicateConfirmation,
                titleVisibility: .visible
            ) {
                Button("Save Anyway") {
                    performSave(allowDuplicate: true)
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("A matching \(viewModel.transactionType.displayName) record for \(viewModel.personName) on this date already exists. Do you still want to create this entry?")
            }
        }
    }

    private func performSave(allowDuplicate: Bool) {
        focusedField = nil
        if let created = viewModel.submit(container: container, allowDuplicate: allowDuplicate) {
            if isPresentedAsSheet {
                dismiss()
            } else {
                coordinator.didCreateRecord(created.id)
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
