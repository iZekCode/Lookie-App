//
//  ReportDateButton.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 10/11/26.
//

import SwiftUI

// The white button with a calendar, a date text and a chevron that opens the date choice.
struct ReportDateButton: View {
    @Environment(\.reportScale) private var scale
    let title: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 20 * scale) {
                Image(decorative: "reportCalendar").resizable().scaledToFit().frame(width: 40 * scale, height: 36 * scale)
                Text(title)
                    .font(ReportFont.make(22 * scale))
                    .foregroundStyle(ReportPalette.green)
                    .wrapsAtLargeText()
                Image(decorative: "reportChevronDown").resizable().scaledToFit().frame(width: 25 * scale, height: 15 * scale)
            }
            .padding(.leading, 28 * scale)
            .padding(.trailing, 23 * scale)
            .frame(minWidth: 381 * scale, minHeight: 76 * scale)
            .background {
                RoundedRectangle(cornerRadius: 10 * scale, style: .continuous).fill(.white)
                    .shadow(color: .black.opacity(0.25), radius: 2 * scale, x: 4 * scale, y: 4 * scale)
            }
            .overlay(RoundedRectangle(cornerRadius: 10 * scale, style: .continuous).stroke(ReportPalette.green, lineWidth: 1))
        }
        .buttonStyle(.tapSound)
        .accessibilityHint("Membuka pilihan tanggal")
    }
}
