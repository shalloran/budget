//
//  BudgetModels.swift
//  budget
//

import Foundation

// value types that map to/from CloudKit records
struct BudgetTransaction: Identifiable, Equatable, Sendable {
    var id: String
    var amount: Double
    var categoryName: String
    var vendor: String
    var notes: String
    var date: Date
    var recordID: String { id }
}

struct BudgetCategory: Identifiable, Equatable, Sendable {
    var id: String
    var name: String
    var iconName: String
    var sortOrder: Int
}
