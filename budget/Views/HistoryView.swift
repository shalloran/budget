//
//  HistoryView.swift
//  budget
//

import SwiftUI

struct HistoryView: View {
    @Environment(BudgetStore.self) private var store
    @State private var dateRange: DateRange = .thisMonth
    @State private var editingTransaction: BudgetTransaction?

    enum DateRange: String, CaseIterable {
        case thisMonth = "This Month"
        case last30 = "Last 30 Days"
        case all = "All Time"
    }

    private var filteredTransactions: [BudgetTransaction] {
        let calendar = Calendar.current
        let now = Date()
        switch dateRange {
        case .thisMonth:
            guard let start = calendar.date(from: calendar.dateComponents([.year, .month], from: now)) else {
                return store.transactions
            }
            return store.transactions.filter { $0.date >= start }
        case .last30:
            guard let start = calendar.date(byAdding: .day, value: -30, to: now) else {
                return store.transactions
            }
            return store.transactions.filter { $0.date >= start }
        case .all:
            return store.transactions
        }
    }

    private var totalSpent: Double {
        filteredTransactions.reduce(0) { $0 + $1.amount }
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    totalCard
                }
                .listRowBackground(
                    RoundedRectangle(cornerRadius: 16)
                        .fill(.ultraThinMaterial)
                        .overlay {
                            RoundedRectangle(cornerRadius: 16)
                                .strokeBorder(
                                    LinearGradient(
                                        colors: [.accentColor.opacity(0.3), .accentColor.opacity(0.08)],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    ),
                                    lineWidth: 1
                                )
                        }
                )
                .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))

                Section {
                    Picker("Range", selection: $dateRange) {
                        ForEach(DateRange.allCases, id: \.self) { range in
                            Text(range.rawValue).tag(range)
                        }
                    }
                    .pickerStyle(.segmented)
                }

                Section {
                    if filteredTransactions.isEmpty {
                        emptyState
                            .listRowBackground(Color.clear)
                            .listRowInsets(EdgeInsets(top: 24, leading: 16, bottom: 24, trailing: 16))
                    } else {
                        ForEach(filteredTransactions) { tx in
                            TransactionRow(transaction: tx)
                                .contentShape(Rectangle())
                                .onTapGesture {
                                    editingTransaction = tx
                                }
                                .contextMenu {
                                    Button {
                                        editingTransaction = tx
                                    } label: {
                                        Label("Edit", systemImage: "pencil")
                                    }
                                    Button {
                                        Task { await store.duplicateTransaction(tx) }
                                    } label: {
                                        Label("Duplicate", systemImage: "doc.on.doc")
                                    }
                                    Button(role: .destructive) {
                                        Task { await store.deleteTransaction(tx) }
                                    } label: {
                                        Label("Delete", systemImage: "trash")
                                    }
                                }
                        }
                        .onDelete { offsets in
                            for index in offsets {
                                Task { await store.deleteTransaction(filteredTransactions[index]) }
                            }
                        }
                    }
                } header: {
                    if !filteredTransactions.isEmpty {
                        Text("Transactions")
                    }
                }
            }
            .appListStyle()
            .appBackground()
            .navigationTitle("History")
            .sheet(item: $editingTransaction) { tx in
                EditTransactionSheet(transaction: tx)
            }
        }
    }

    private var totalCard: some View {
        VStack(spacing: 4) {
            Text("Total Spent")
                .font(.subheadline)
                .fontWeight(.medium)
                .foregroundStyle(.secondary)
            Text(totalSpent, format: .currency(code: "USD"))
                .font(.system(size: 36, weight: .bold, design: .rounded))
                .contentTransition(.numericText())
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 20)
    }

    private var emptyState: some View {
        VStack(spacing: 12) {
            Image(systemName: "tray")
                .font(.system(size: 40))
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(.tertiary)
            Text("No transactions yet")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Text("Add your first expense in the Add tab")
                .font(.caption)
                .foregroundStyle(.tertiary)
        }
        .frame(maxWidth: .infinity)
    }
}

struct TransactionRow: View {
    let transaction: BudgetTransaction

    var body: some View {
        HStack(spacing: 14) {
            categoryIcon
            VStack(alignment: .leading, spacing: 2) {
                Text(transaction.vendor.isEmpty ? "Unknown" : transaction.vendor)
                    .font(.body)
                    .fontWeight(.medium)
                Text(transaction.date, format: .dateTime.month(.abbreviated).day())
                    .font(.caption)
                    .foregroundStyle(.secondary)
                if !transaction.notes.isEmpty {
                    Text(transaction.notes)
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                        .lineLimit(2)
                }
            }
            Spacer()
            Text(transaction.amount, format: .currency(code: "USD"))
                .font(.body)
                .fontWeight(.semibold)
        }
    }

    private var categoryIcon: some View {
        let tint = CategoryStyle.color(for: transaction.categoryName)
        return Image(systemName: CategoryStyle.icon(for: transaction.categoryName))
            .font(.title3)
            .symbolRenderingMode(.hierarchical)
            .foregroundStyle(tint)
            .frame(width: 36, height: 36)
            .background(tint.opacity(0.15))
            .clipShape(Circle())
    }
}
