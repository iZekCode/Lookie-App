//
//  ReportDateButton.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 10/11/26.
//

import SwiftUI

// The light-blue button with a calendar, a date text and a chevron that opens the date choice.
struct ReportDateButton: View {
    @Environment(\.reportScale) private var scale
    let title: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 14 * scale) {
                Image(systemName: "calendar")
                    .scaledFont(size: 28 * scale, weight: .regular)
                Text(title)
                    .scaledFont(size: 28 * scale, weight: .semibold)
                    .wrapsAtLargeText()
                Image(systemName: "chevron.down")
                    .scaledFont(size: 22 * scale, weight: .semibold)
            }
            .foregroundStyle(ReportColors.blueButtonText)
            .padding(.horizontal, 24 * scale)
            .frame(minHeight: 80 * scale)
            .background(ReportColors.blueSoft, in: Capsule())
            .overlay(Capsule().stroke(ReportColors.blueEdge, lineWidth: 2))
        }
        .buttonStyle(.tapSound)
        .accessibilityHint("Membuka pilihan tanggal")
    }
}
