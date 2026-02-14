//
//  budgetApp.swift
//  budget
//

import SwiftUI

@main
struct budgetApp: App {
    @State private var store = BudgetStore()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(store)
                .task {
                    await store.load()
                }
        }
    }
}

struct RootView: View {
    @Environment(BudgetStore.self) private var store

    var body: some View {
        Group {
            switch store.state {
            case .loading:
                LoadingView()
            case .needsSetup:
                SetupView()
            case .ready:
                MainTabView()
            case .error:
                SetupView()
            }
        }
    }
}

struct LoadingView: View {
    var body: some View {
        VStack(spacing: 16) {
            ProgressView()
            Text("Loading…")
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .appBackground()
    }
}
