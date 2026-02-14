//
//  AppBackground.swift
//  budget
//

import SwiftUI
#if os(iOS) || os(visionOS)
import UIKit
#elseif os(macOS)
import AppKit
#endif

extension View {
    // grouped-style background that works on all platforms
    func appBackground() -> some View {
#if os(macOS)
        background(Color(nsColor: .windowBackgroundColor))
#else
        background(Color(uiColor: .systemGroupedBackground))
#endif
    }

    // inset grouped on iOS/visionOS, plain on macOS
    func appListStyle() -> some View {
#if os(macOS)
        listStyle(.plain)
#else
        listStyle(.insetGrouped)
#endif
    }
}
