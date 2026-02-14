//
//  AccountView.swift
//  budget
//

import SwiftUI

struct AccountView: View {
    @Environment(BudgetStore.self) private var store
    @State private var showShareSheet = false

    var body: some View {
        NavigationStack {
            List {
                Section {
                    HStack(spacing: 16) {
                        Image(systemName: "person.crop.circle.fill")
                            .font(.system(size: 60))
                            .symbolRenderingMode(.hierarchical)
                            .foregroundStyle(Color.accentColor)
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Household Budget")
                                .font(.title2)
                                .fontWeight(.semibold)
                            Text("Shared via iCloud")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                    }
                    .padding(.vertical, 8)
                }
                .listRowBackground(Color.clear)

                Section("Share") {
                    Button {
                        showShareSheet = true
                    } label: {
                        Label("Share Invite Link", systemImage: "person.badge.plus")
                    }
                    .disabled(store.shareURL == nil)
                    Text("Invite family members to contribute. They'll need the link to join.")
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                }
            }
            .appListStyle()
            .appBackground()
            .navigationTitle("Account")
            .sheet(isPresented: $showShareSheet) {
                if let url = store.shareURL {
                    ShareSheet(items: [url])
                }
            }
        }
    }
}
