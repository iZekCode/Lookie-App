//
//  WoodBackButton.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 09/11/26.
//

import SwiftUI

// A cream wooden arrow pointing left, for going back one step; `scale` turns Figma points into screen points (drawn at 0.87 of its first Figma size, the size the review page set).
struct WoodBackButton: View {
    var scale: CGFloat = 1
    let action: () -> Void
    @ScaledMetric(relativeTo: .largeTitle) private var growth: CGFloat = 1

    private static let shrink: CGFloat = 0.87

    var body: some View {
        let scale = scale * Self.shrink * Theme.grown(growth)
        Button(action: action) {
            Image(decorative: "woodBack")
                .resizable()
                .frame(width: 180 * scale, height: 90 * scale)
                .shadow(color: .black.opacity(0.25), radius: 2 * scale, x: 5 * scale, y: 5 * scale)
                .frame(minHeight: Theme.minTap)
                .contentShape(Rectangle())
        }
        .buttonStyle(.tapSound)
        .accessibilityLabel("Kembali")
    }
}

#Preview {
    WoodBackButton {}
        .padding()
        .background(.brown)
}
