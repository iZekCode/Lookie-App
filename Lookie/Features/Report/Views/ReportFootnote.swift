//
//  ReportFootnote.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 23/11/26.
//

import SwiftUI

// The small note at the bottom of a report page: the numbers above it are camera estimates, not a clinical measurement.
struct ReportFootnote: View {
    @Environment(\.reportScale) private var scale

    var body: some View {
        Text("*Semua data pada laporan ini berdasarkan perkiraan kamera, bukan pengukuran klinis")
            .reportFont(size: 20 * scale, weight: .regular)
            .foregroundStyle(ReportColors.gray)
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
    }
}
