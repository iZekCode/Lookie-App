//
//  WoodSliceButton.swift
//  Rona
//
//  Created by Filbert Naldo Wijaya on 09/11/26.
//

import SwiftUI

// A round slice of tree trunk with a dark brown sign burnt on it (a gear for the settings unless another symbol is given); `scale` turns Figma points into screen points.
struct WoodSliceButton: View {
    var scale: CGFloat = 1
    var symbol: String?
    var label: LocalizedStringKey = "Pengaturan"
    let action: () -> Void

    private static let ink = Color(red: 0.325, green: 0.165, blue: 0.075)

    var body: some View {
        Button(action: action) {
            slice
                .frame(width: 86.3 * scale, height: 85 * scale)
                .frame(minWidth: Theme.minTap, minHeight: Theme.minTap)
                .contentShape(Circle())
        }
        .buttonStyle(.tapSound)
        .accessibilityLabel(label)
    }

    @ViewBuilder private var slice: some View {
        if let symbol {
            ZStack {
                Image("woodSlice").resizable()
                Image(systemName: symbol)
                    .font(.system(size: 36 * scale, weight: .bold))
                    .foregroundStyle(Self.ink)
                    .contentTransition(.symbolEffect(.replace))
            }
        } else {
            Image("woodSettings").resizable()
        }
    }
}

#Preview {
    HStack {
        WoodSliceButton(symbol: "chevron.left", label: "Keluar") {}
        WoodSliceButton {}
        WoodSliceButton(symbol: "arrow.counterclockwise", label: "Ulangi") {}
        WoodSliceButton(symbol: "camera.fill", label: "Kamera") {}
    }
    .padding()
    .background(.gray)
}
