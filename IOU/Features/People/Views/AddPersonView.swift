import SwiftUI

/// Sheet for adding a new PersonProfile in People & Debt Management.
struct AddPersonView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(DependencyContainer.self) private var container

    @State private var name: String = ""
    @State private var contactNote: String = ""
    @State private var selectedColorHex: String = AppConstants.avatarPaletteHex.first ?? "#4169E1"
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            Form {
                Section("Person Details") {
                    TextField("Full Name", text: $name)
                        .textContentType(.name)

                    TextField("Phone or Note (optional)", text: $contactNote)
                }

                Section("Avatar Color") {
                    HStack(spacing: 14) {
                        ForEach(AppConstants.avatarPaletteHex, id: \.self) { hex in
                            Circle()
                                .fill(Color(hex: hex))
                                .frame(width: 34, height: 34)
                                .overlay(
                                    Circle()
                                        .stroke(Color.primary, lineWidth: selectedColorHex == hex ? 2.5 : 0)
                                        .padding(-3)
                                )
                                .onTapGesture {
                                    selectedColorHex = hex
                                }
                        }
                    }
                    .padding(.vertical, 6)
                }

                if let errorMessage {
                    Section {
                        Label(errorMessage, systemImage: "exclamationmark.triangle.fill")
                            .font(.subheadline)
                            .foregroundStyle(AppTheme.danger)
                    }
                }
            }
            .navigationTitle("Add Person")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        savePerson()
                    }
                    .fontWeight(.semibold)
                }
            }
        }
    }

    private func savePerson() {
        do {
            _ = try container.persistenceService.findOrCreatePerson(
                named: name,
                contactNote: contactNote,
                avatarColorHex: selectedColorHex
            )
            container.refreshRecords()
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
