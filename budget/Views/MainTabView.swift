//
//  MainTabView.swift
//  budget
//

import SwiftUI

struct MainTabView: View {
    @Environment(BudgetStore.self) private var store
    @State private var selectedTab = 0

    var body: some View {
        TabView(selection: $selectedTab) {
            AddTransactionView()
                .tabItem { Label("Add", systemImage: "plus.circle.fill") }
                .tag(0)

            HistoryView()
                .tabItem { Label("History", systemImage: "chart.bar.fill") }
                .tag(1)

            AccountView()
                .tabItem { Label("Account", systemImage: "person.crop.circle.fill") }
                .tag(2)
        }
        .tint(.accentColor)
    }
}
