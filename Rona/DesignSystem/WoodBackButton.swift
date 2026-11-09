//
//  WoodBackButton.swift
//  Rona
//
//  Created by Filbert Naldo Wijaya on 09/11/26.
//

import SwiftUI

// A cream wooden arrow pointing left, for going back one step; `scale` turns Figma points into screen points.
struct WoodBackButton: View {
    var scale: CGFloat = 1
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image("woodBack")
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
