//
//  PDFPage.swift
//  Lookie
//
//  Created by Rizki Laeli on 12/11/26.
//

import SwiftUI

// One A4 sheet of a PDF report: plain white paper with the Lookie letterhead on top and a small footer.
struct PDFPage<Content: View>: View {
    // A4 in points (595.28 by 841.89).
    static var width: CGFloat { 595.28 }
    static var height: CGFloat { 841.89 }

    // The room left under the letterhead and above the footer, and the width of a page's content.
    static var contentHeight: CGFloat { 680 }
    static var contentWidth: CGFloat { width - 80 }

    let now: Date
    let calendar: Calendar
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            letterhead
            content
                .padding(.top, 12)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            footer
        }
        .padding(.horizontal, 40)
        .padding(.vertical, 34)
        .frame(width: Self.width, height: Self.height, alignment: .topLeading)
        .background(Color.white)
        .environment(\.colorScheme, .light)
        .dynamicTypeSize(.large)
    }

    private var letterhead: some View {
        HStack(alignment: .center, spacing: 10) {
            Image(systemName: "paintbrush.pointed.fill")
                .font(.system(size: 24))
                .foregroundStyle(ReportPalette.green)
            VStack(alignment: .leading, spacing: 0) {
                Text("Lookie")
                    .font(ReportFont.make(30))
                    .foregroundStyle(ReportPalette.green)
                Text("Laporan aktivitas menggambar anak")
                    .font(.system(size: 9))
                    .foregroundStyle(ReportPalette.gray)
            }
            Spacer()
            Text("Dibuat pada \(PDFFormat.date(now, calendar: calendar))")
                .font(.system(size: 9))
                .foregroundStyle(ReportPalette.gray)
        }
        .padding(.bottom, 8)
        .overlay(alignment: .bottom) { Rectangle().fill(ReportPalette.green).frame(height: 1.5) }
    }

    private var footer: some View {
        Text("*Pengukuran berdasarkan perkiraan kamera, bukan pengukuran klinis")
            .font(.system(size: 8))
            .foregroundStyle(ReportPalette.gray)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.top, 6)
            .overlay(alignment: .top) { Rectangle().fill(ReportPalette.border).frame(height: 0.5) }
    }
}
