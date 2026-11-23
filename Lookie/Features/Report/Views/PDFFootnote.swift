//
//  PDFFootnote.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 23/11/26.
//

import SwiftUI

// The small note at the bottom of a report sheet: all the numbers are camera estimates, not a clinical measurement (the same words as the screen's).
struct PDFFootnote: View {
    var body: some View {
        Text("*Semua data pada laporan ini berdasarkan perkiraan kamera, bukan pengukuran klinis")
            .font(ReportFonts.font(pdfPx(20)))
            .foregroundStyle(ReportColors.gray)
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
    }
}
