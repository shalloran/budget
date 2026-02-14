//
//  CategoryStyle.swift
//  budget
//

import SwiftUI

// maps category names to icon + tint for that appley look
struct CategoryStyle {
    static func icon(for name: String) -> String {
        let map: [String: String] = [
            "Groceries": "cart.fill",
            "Dining": "fork.knife",
            "Transport": "car.fill",
            "Shopping": "bag.fill",
            "Entertainment": "film.fill",
            "Bills": "doc.text.fill",
            "Other": "ellipsis.circle.fill"
        ]
        return map[name] ?? "circle.fill"
    }

    static func color(for name: String) -> Color {
        let map: [String: Color] = [
            "Groceries": .green,
            "Dining": .orange,
            "Transport": .blue,
            "Shopping": .pink,
            "Entertainment": .purple,
            "Bills": .red,
            "Other": .gray
        ]
        return map[name] ?? .accentColor
    }
}
