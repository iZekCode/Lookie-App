//
//  ReportModeSwitch.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 10/11/26.
//

import SwiftUI

// The two-way switch under the title: one painting at a time ("Per Lukisan"), or a whole date range ("Keseluruhan").
struct ReportModeSwitch: View {
    @Environment(\.reportScale) private var scale
    let selection: ReportStage.Mode
    let onSelect: (ReportStage.Mode) -> Void

    var body: some View {
        HStack(spacing: 0) {
            option("Per Lukisan", mode: .daily)
            option("Keseluruhan", mode: .overall)
        }
        .padding(3 * scale)
        .frame(width: 600 * scale)
        .background(.white, in: Capsule())
        .overlay(Capsule().stroke(ReportColors.blueEdge, lineWidth: 1))
    }

    private func option(_ title: LocalizedStringKey, mode: ReportStage.Mode) -> some View {
        Button {
            withAnimation(.easeInOut(duration: 0.2)) { onSelect(mode) }
        } label: {
            Text(title)
                .scaledFont(size: 32 * scale, weight: selection == mode ? .semibold : .regular)
                .foregroundStyle(selection == mode ? ReportColors.blueText : ReportColors.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .frame(maxWidth: .infinity, minHeight: 62 * scale)
                .background(selection == mode ? ReportColors.blueButton : .clear, in: Capsule())
                .contentShape(Capsule())
        }
        .buttonStyle(.tapSound)
        .accessibilityAddTraits(selection == mode ? .isSelected : [])
    }
}
