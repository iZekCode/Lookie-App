//
//  RomSideToggle.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 11/11/26.
//

import SwiftUI

// A pill with two choices, right hand and left hand, for the ROM chart.
struct RomSideToggle: View {
    @Environment(\.reportScale) private var scale
    @Binding var side: Side

    var body: some View {
        HStack(spacing: 4 * scale) {
            option("Kanan", .right)
            option("Kiri", .left)
        }
        .padding(4 * scale)
        .frame(width: 380 * scale, height: 57 * scale)
        .background(.white, in: Capsule())
        .overlay(Capsule().stroke(ReportPalette.green, lineWidth: 1))
    }

    private func option(_ title: LocalizedStringKey, _ choice: Side) -> some View {
        Button {
            withAnimation(.easeInOut(duration: 0.2)) { side = choice }
        } label: {
            Text(title)
                .font(ReportFont.make(22 * scale))
                .foregroundStyle(side == choice ? .white : .black)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(side == choice ? ReportPalette.green : .clear, in: Capsule())
                .contentShape(Capsule())
        }
        .buttonStyle(.tapSound)
        .accessibilityAddTraits(side == choice ? .isSelected : [])
    }
}
