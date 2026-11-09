//
//  WoodSliceButton.swift
//  Rona
//
//  Created by Filbert Naldo Wijaya on 09/11/26.
//

import SwiftUI

// A round slice of tree trunk with a gear on it, for opening the settings; `scale` turns Figma points into screen points.
struct WoodSliceButton: View {
    var scale: CGFloat = 1
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image("woodSettings")
                .resizable()
                .frame(width: 120 * scale, height: 118 * scale)
                .frame(minWidth: Theme.minTap, minHeight: Theme.minTap)
                .contentShape(Circle())
        }
        .buttonStyle(.tapSound)
        .accessibilityLabel("Pengaturan")
    }
}

#Preview {
    WoodSliceButton {}
        .padding()
        .background(.gray)
}
