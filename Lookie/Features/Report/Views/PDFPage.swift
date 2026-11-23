//
//  PDFPage.swift
//  Lookie
//
//  Created by Rizki Laeli on 12/11/26.
//

import SwiftUI

// A length from the Figma sheet (1425 wide) turned into points on the A4 sheet.
func pdfPx(_ value: CGFloat) -> CGFloat {
    value * PDFPage<EmptyView>.unit
}

// One A4 sheet of a PDF report: white paper with the Lookie logo, name and date on top and a small footer.
struct PDFPage<Content: View>: View {
    static var width: CGFloat { 595.28 }
    static var height: CGFloat { 841.89 }
    static var unit: CGFloat { width / 1425 }

    static var contentHeight: CGFloat { 1627 * unit }
    static var contentWidth: CGFloat { width - 160 * unit }

    let now: Date
    let calendar: Calendar
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            letterhead
                .padding(.bottom, pdfPx(32))
                .overlay(alignment: .bottom) { Rectangle().fill(ReportColors.line).frame(height: 1) }
            content
                .padding(.top, pdfPx(32))
                .padding(.bottom, pdfPx(8))
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            footer
        }
        .padding(.horizontal, pdfPx(80))
        .padding(.top, pdfPx(72))
        .padding(.bottom, pdfPx(68))
        .frame(width: Self.width, height: Self.height, alignment: .topLeading)
        .background(Color.white)
        .environment(\.colorScheme, .light)
        .dynamicTypeSize(.large)
    }

    private var letterhead: some View {
        HStack(alignment: .center, spacing: pdfPx(24)) {
            Image(decorative: "reportLogo")
                .resizable().scaledToFit()
                .frame(width: pdfPx(120), height: pdfPx(120))
            VStack(alignment: .leading, spacing: 0) {
                Text("Lookie")
                    .font(ReportFonts.font(pdfPx(72), .bold))
                    .foregroundStyle(ReportColors.navy)
                Text("Laporan bermain anak")
                    .font(ReportFonts.font(pdfPx(28)))
                    .foregroundStyle(ReportColors.slate)
            }
            Spacer()
            Text("dibuat pada \(PDFFormat.date(now, calendar: calendar))")
                .font(ReportFonts.font(pdfPx(28)))
                .foregroundStyle(ReportColors.slate)
        }
        .frame(height: pdfPx(120))
    }

    private var footer: some View {
        VStack(alignment: .leading, spacing: pdfPx(20)) {
            Rectangle().fill(ReportColors.line).frame(height: 1)
            Text("Lookie · Laporan aktivitas menggambar anak")
                .font(ReportFonts.font(pdfPx(28)))
                .foregroundStyle(ReportColors.slate)
        }
    }
}
