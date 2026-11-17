//
//  WoodSliceButton.swift
//  Lookie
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
    @ScaledMetric(relativeTo: .largeTitle) private var growth: CGFloat = 1

    private static let ink = Color(red: 0.325, green: 0.165, blue: 0.075)

    var body: some View {
        let grown = Theme.grown(growth)
        return Button(action: action) {
            slice
                .frame(width: 86.3 * scale * grown, height: 85 * scale * grown)
                .frame(minWidth: Theme.minTap, minHeight: Theme.minTap)
                .contentShape(Circle())
        }
        .buttonStyle(.tapSound)
        .accessibilityLabel(label)
    }

    @ViewBuilder private var slice: some View {
        if let symbol {
            ZStack {
                Image(decorative: "woodSlice").resizable()
                Image(systemName: symbol)
                    .scaledFont(size: 36 * scale, weight: .bold)
                    .foregroundStyle(Self.ink)
                    .contentTransition(.symbolEffect(.replace))
            }
        } else {
            Image(decorative: "woodSettings").resizable()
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
