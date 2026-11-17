//
//  ReportModeSwitch.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 10/11/26.
//

import SwiftUI

// The two-way switch under the title: one painting at a time, or a whole date range.
struct ReportModeSwitch: View {
    @Environment(\.reportScale) private var scale
    let selection: ReportStage.Mode
    let onSelect: (ReportStage.Mode) -> Void

    var body: some View {
        HStack(spacing: 4 * scale) {
            option("Aktivitas harian", mode: .daily)
            option("Aktivitas keseluruhan", mode: .overall)
        }
        .padding(4 * scale)
        .frame(maxWidth: 1000 * scale)
        .background { Capsule().fill(.white).shadow(color: .black.opacity(0.25), radius: 2 * scale, x: 0, y: 2 * scale) }
        .overlay(Capsule().stroke(ReportPalette.green, lineWidth: 1))
    }

    private func option(_ title: LocalizedStringKey, mode: ReportStage.Mode) -> some View {
        Button {
            withAnimation(.easeInOut(duration: 0.2)) { onSelect(mode) }
        } label: {
            Text(title)
                .font(ReportFont.make(34 * scale))
                .foregroundStyle(selection == mode ? .white : .black)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.vertical, 8 * scale)
                .frame(maxWidth: .infinity, minHeight: 68 * scale)
                .background(selection == mode ? ReportPalette.green : .clear, in: Capsule())
                .contentShape(Capsule())
        }
        .buttonStyle(.tapSound)
        .accessibilityAddTraits(selection == mode ? .isSelected : [])
    }
}
