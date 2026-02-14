//
//  BudgetStore.swift
//  budget
//

import Foundation
import SwiftUI

@Observable
@MainActor
final class BudgetStore {
    private let service = CloudKitBudgetService()
    
    var transactions: [BudgetTransaction] = []
    var categories: [BudgetCategory] = []
    var state: BudgetState = .loading
    private(set) var shareURL: URL? = {
        UserDefaults.standard.string(forKey: "householdShareURL").flatMap { URL(string: $0) }
    }() {
        didSet {
            UserDefaults.standard.set(shareURL?.absoluteString, forKey: "householdShareURL")
        }
    }
    var errorMessage: String?
    
    enum BudgetState: Equatable {
        case loading
        case needsSetup
        case ready
        case error(String)
    }
    
    init() {}
    
    func load() async {
        state = .loading
        errorMessage = nil
        do {
            let hasAccess = await service.hasHouseholdAccess()
            if !hasAccess {
                state = .needsSetup
                return
            }
            try await refresh()
            state = .ready
        } catch {
            state = .error(error.localizedDescription)
            errorMessage = error.localizedDescription
        }
    }
    
    func refresh() async throws {
        categories = try await service.fetchCategories()
        transactions = try await service.fetchTransactions()
    }
    
    func createHousehold() async {
        state = .loading
        errorMessage = nil
        do {
            let url = try await service.createHouseholdAndShare()
            shareURL = url
            try await refresh()
            state = .ready
        } catch {
            state = .error(error.localizedDescription)
            errorMessage = error.localizedDescription
        }
    }
    
    func acceptShare(url: URL) async {
        state = .loading
        errorMessage = nil
        do {
            try await service.acceptShare(url: url)
            try await refresh()
            state = .ready
        } catch {
            state = .error(error.localizedDescription)
            errorMessage = error.localizedDescription
        }
    }
    
    func addTransaction(amount: Double, categoryName: String, vendor: String, notes: String) async {
        let tx = BudgetTransaction(
            id: UUID().uuidString,
            amount: amount,
            categoryName: categoryName,
            vendor: vendor,
            notes: notes,
            date: Date()
        )
        do {
            try await service.saveNewTransaction(tx)
            try await refresh()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
    
    func updateTransaction(_ tx: BudgetTransaction) async {
        do {
            try await service.updateTransaction(tx)
            if let idx = transactions.firstIndex(where: { $0.id == tx.id }) {
                transactions[idx] = tx
            }
            try await refresh()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
    
    func deleteTransaction(_ tx: BudgetTransaction) async {
        do {
            try await service.deleteTransaction(id: tx.id)
            try await refresh()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
    
    func duplicateTransaction(_ tx: BudgetTransaction) async {
        let copy = BudgetTransaction(
            id: UUID().uuidString,
            amount: tx.amount,
            categoryName: tx.categoryName,
            vendor: tx.vendor,
            notes: tx.notes,
            date: Date()
        )
        do {
            try await service.saveNewTransaction(copy)
            try await refresh()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
