//
//  AccountView.swift
//  budget
//

import SwiftUI

struct AccountView: View {
    @Environment(BudgetStore.self) private var store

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
                    if let url = store.shareURL {
                        ShareLink(item: url, subject: Text("Household Budget Invite"), message: Text("Join our shared budget—paste this link in the app to get started.")) {
                            Label("Share Invite Link", systemImage: "person.badge.plus")
                        }
                    } else {
                        Label("Share Invite Link", systemImage: "person.badge.plus")
                            .foregroundStyle(.tertiary)
                    }
                    Text("Invite family members to contribute. They'll need the link to join.")
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                }
            }
            .appListStyle()
            .appBackground()
            .navigationTitle("Account")
        }
    }
}
