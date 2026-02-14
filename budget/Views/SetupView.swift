//
//  SetupView.swift
//  budget
//

import SwiftUI
#if os(iOS) || os(visionOS)
import UIKit
#elseif os(macOS)
import AppKit
#endif

struct SetupView: View {
    @Environment(BudgetStore.self) private var store
    @State private var inviteURL = ""
    @State private var showShareSheet = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 32) {
                    header
                    if case .error(let msg) = store.state {
                        errorBanner(msg)
                    }
                    createSection
                    joinSection
                }
                .padding()
            }
            .appBackground()
            .navigationTitle("Household Budget")
            .sheet(isPresented: $showShareSheet) {
                if let url = store.shareURL {
                    ShareSheet(items: [url])
                }
            }
        }
    }

    private var header: some View {
        VStack(spacing: 12) {
            Image(systemName: "person.2.circle")
                .font(.system(size: 60))
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(Color.accentColor)
            Text("Share your budget with family")
                .font(.title2)
                .fontWeight(.semibold)
                .multilineTextAlignment(.center)
            Text("Create a household to get started, or join one with an invite link.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(.top, 20)
    }

    private func errorBanner(_ msg: String) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: "hazardsign")
                Text(msg)
                    .font(.subheadline)
                Spacer()
            }
            if msg.lowercased().contains("icloud") {
                Button {
                    openSettings()
                } label: {
                    Label("Open Settings", systemImage: "gear")
                }
            }
        }
        .padding()
        .background(Color.red.opacity(0.15))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private func openSettings() {
#if os(iOS) || os(visionOS)
        if let url = URL(string: UIApplication.openSettingsURLString) {
            UIApplication.shared.open(url)
        }
#elseif os(macOS)
        NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preferences.AppleIDPrefPane")!)
#endif
    }

    private var createSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Create Household")
                .font(.headline)
            Text("You'll be the owner. Create the budget and invite a family member.")
                .font(.caption)
                .foregroundStyle(.secondary)
            Button {
                Task { await store.createHousehold() }
            } label: {
                Label("Create & Get Invite Link", systemImage: "plus.circle.fill")
                    .frame(maxWidth: .infinity)
                    .padding()
            }
            .buttonStyle(.borderedProminent)
            .buttonBorderShape(.roundedRectangle(radius: 12))
            .disabled(store.state == .loading)
            if store.shareURL != nil {
                Button {
                    showShareSheet = true
                } label: {
                    Label("Share Link", systemImage: "square.and.arrow.up")
                        .frame(maxWidth: .infinity)
                        .padding()
                }
                .buttonStyle(.bordered)
            }
        }
        .padding()
        .background {
            RoundedRectangle(cornerRadius: 12)
                .fill(.ultraThinMaterial)
        }
    }

    private var joinSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Join Household")
                .font(.headline)
            Text("Have an invite link? Paste it below to join.")
                .font(.caption)
                .foregroundStyle(.secondary)
            TextField("Invite link", text: $inviteURL)
                .textContentType(.URL)
#if os(iOS) || os(visionOS)
                .autocapitalization(.none)
#endif
                .padding()
            Button {
                guard let url = URL(string: inviteURL) else { return }
                Task { await store.acceptShare(url: url) }
            } label: {
                Label("Accept Invite", systemImage: "person.badge.plus")
                    .frame(maxWidth: .infinity)
                    .padding()
            }
            .buttonStyle(.bordered)
            .disabled(inviteURL.isEmpty || store.state == .loading)
        }
        .padding()
        .background {
            RoundedRectangle(cornerRadius: 12)
                .fill(.ultraThinMaterial)
        }
    }
}

#if os(iOS) || os(visionOS)
struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}
#else
struct ShareSheet: View {
    let items: [Any]

    var body: some View {
        VStack(spacing: 20) {
            Text("Share this link with your family member")
                .font(.headline)
            if let url = items.first as? URL {
                Text(url.absoluteString)
                    .font(.caption)
                    .textSelection(.enabled)
                    .padding()
            }
        }
        .padding()
    }
}
#endif
