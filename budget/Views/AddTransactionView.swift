//
//  AddTransactionView.swift
//  budget
//

import SwiftUI

struct AddTransactionView: View {
    @Environment(BudgetStore.self) private var store

    @State private var amount: Double = 0
    @State private var selectedCategoryName: String?
    @State private var vendor = ""
    @State private var notes = ""
    @State private var savedPulse = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    amountCard
                    categorySection
                    detailsSection
                }
                .padding()
            }
            .appBackground()
            .navigationTitle("Add Expense")
            .safeAreaInset(edge: .bottom) {
                addButton
            }
        }
    }

    private var addButton: some View {
        Button {
            Task { await saveTransaction() }
        } label: {
            Text("Add")
                .font(.headline)
                .fontWeight(.semibold)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
        }
        .buttonStyle(.borderedProminent)
        .buttonBorderShape(.roundedRectangle(radius: 14))
        .controlSize(.large)
        .disabled(!canSave)
    }

    private var amountCard: some View {
        VStack(spacing: 8) {
            Text("Amount")
                .font(.subheadline)
                .fontWeight(.medium)
                .foregroundStyle(.secondary)
            TextField("0.00", value: $amount, format: .currency(code: "USD"))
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
        .scaleEffect(savedPulse ? 1.02 : 1)
        .animation(.spring(response: 0.3, dampingFraction: 0.6), value: savedPulse)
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
        let isSelected = selectedCategoryName == cat.name
        let tint = CategoryStyle.color(for: cat.name)
        return Button {
            withAnimation(.snappy(duration: 0.25)) {
                selectedCategoryName = cat.name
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

    private var detailsSection: some View {
        VStack(spacing: 0) {
            TextField("Store or merchant", text: $vendor)
                .padding()
            Divider()
                .padding(.leading)
            TextField("Notes (optional)", text: $notes, axis: .vertical)
                .lineLimit(2...4)
                .padding()
        }
        .background {
            RoundedRectangle(cornerRadius: 12)
                .fill(.ultraThinMaterial)
        }
    }

    private var canSave: Bool {
        amount > 0 && selectedCategoryName != nil
    }

    private func saveTransaction() async {
        guard amount > 0,
              let name = selectedCategoryName else { return }
        savedPulse = true
        await store.addTransaction(
            amount: amount,
            categoryName: name,
            vendor: vendor,
            notes: notes
        )
        amount = 0
        selectedCategoryName = nil
        vendor = ""
        notes = ""
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(0.3))
            savedPulse = false
        }
    }
}
