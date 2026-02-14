//
//  EditTransactionSheet.swift
//  budget
//

import SwiftUI

struct EditTransactionSheet: View {
    @Environment(BudgetStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var transaction: BudgetTransaction
    @State private var showDeleteConfirm = false

    init(transaction: BudgetTransaction) {
        _transaction = State(initialValue: transaction)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    amountCard
                    categorySection
                    dateSection
                    detailsSection
                    deleteButton
                }
                .padding()
            }
            .appBackground()
            .navigationTitle("Edit Transaction")
#if os(iOS) || os(visionOS)
            .navigationBarTitleDisplayMode(.inline)
#endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .primaryAction) {
                    Button("Save") { saveAndDismiss() }
                        .fontWeight(.semibold)
                        .disabled(!canSave)
                }
            }
            .confirmationDialog("Delete Transaction", isPresented: $showDeleteConfirm) {
                Button("Delete", role: .destructive) {
                    deleteAndDismiss()
                }
            } message: {
                Text("This cannot be undone.")
            }
        }
    }

    private var amountCard: some View {
        VStack(spacing: 8) {
            Text("Amount")
                .font(.subheadline)
                .fontWeight(.medium)
                .foregroundStyle(.secondary)
            TextField("0.00", value: $transaction.amount, format: .currency(code: "USD"))
                .font(.system(size: 44, weight: .bold, design: .rounded))
                .multilineTextAlignment(.center)
#if os(iOS) || os(visionOS)
                .keyboardType(.decimalPad)
#endif
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 28)
        .background {
            RoundedRectangle(cornerRadius: 16)
                .fill(.ultraThinMaterial)
                .overlay {
                    RoundedRectangle(cornerRadius: 16)
                        .strokeBorder(
                            LinearGradient(
                                colors: [.accentColor.opacity(0.4), .accentColor.opacity(0.1)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 1
                        )
                }
        }
    }

    private var categorySection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Category")
                .font(.subheadline)
                .fontWeight(.semibold)
                .foregroundStyle(.secondary)
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 80))], spacing: 12) {
                ForEach(store.categories) { cat in
                    categoryChip(cat)
                }
            }
        }
    }

    private func categoryChip(_ cat: BudgetCategory) -> some View {
        let isSelected = transaction.categoryName == cat.name
        let tint = CategoryStyle.color(for: cat.name)
        return Button {
            withAnimation(.snappy(duration: 0.25)) {
                transaction.categoryName = cat.name
            }
        } label: {
            VStack(spacing: 6) {
                Image(systemName: cat.iconName)
                    .font(.title2)
                    .symbolRenderingMode(.hierarchical)
                    .foregroundStyle(isSelected ? .white : tint)
                Text(cat.name)
                    .font(.caption2)
                    .fontWeight(.medium)
                    .lineLimit(1)
                    .foregroundStyle(isSelected ? .white : .primary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .background {
                RoundedRectangle(cornerRadius: 12)
                    .fill(isSelected ? tint : tint.opacity(0.12))
            }
        }
        .buttonStyle(.plain)
    }

    private var dateSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Date")
                .font(.subheadline)
                .fontWeight(.semibold)
                .foregroundStyle(.secondary)
            DatePicker("Date", selection: $transaction.date, displayedComponents: .date)
                .datePickerStyle(.field)
        }
    }

    private var deleteButton: some View {
        Button(role: .destructive) {
            showDeleteConfirm = true
        } label: {
            Label("Delete Transaction", systemImage: "trash")
                .frame(maxWidth: .infinity)
        }
        .padding(.top, 8)
    }

    private var detailsSection: some View {
        VStack(spacing: 0) {
            TextField("Store or merchant", text: $transaction.vendor)
                .padding()
            Divider()
                .padding(.leading)
            TextField("Notes (optional)", text: $transaction.notes, axis: .vertical)
                .lineLimit(2...4)
                .padding()
        }
        .background {
            RoundedRectangle(cornerRadius: 12)
                .fill(.ultraThinMaterial)
        }
    }

    private var canSave: Bool {
        transaction.amount > 0 && !transaction.categoryName.isEmpty
    }

    private func saveAndDismiss() {
        Task { @MainActor in
            await store.updateTransaction(transaction)
            dismiss()
        }
    }

    private func deleteAndDismiss() {
        Task {
            await store.deleteTransaction(transaction)
        }
        dismiss()
    }
}
