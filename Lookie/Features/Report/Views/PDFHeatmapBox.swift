//
//  PDFHeatmapBox.swift
//  Lookie
//
//  Created by Rizki Laeli on 12/11/26.
//

import SwiftUI

// Where the hands painted on the canvas, drawn on white with faint lines that cut the canvas into the nine parts the insight names.
struct PDFHeatmapBox: View {
    let cells: [Double]?

    var body: some View {
        PDFBox(title: "Heatmap", stretches: true) {
            if let cells, let image = HeatmapImage.make(cells: cells, tint: nil) {
                Color.white
                    .aspectRatio(CGFloat(SessionStats.heatmapColumns) / CGFloat(SessionStats.heatmapRows), contentMode: .fit)
                    .overlay { Image(decorative: image, scale: 1).resizable().interpolation(.high).blur(radius: 5) }
                    .overlay { grid }
                    .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 6, style: .continuous).stroke(ReportPalette.border, lineWidth: 1))
            } else {
                Text("Belum ada data")
                    .font(ReportFont.make(14))
                    .foregroundStyle(ReportPalette.gray)
            }
        }
    }

    private var grid: some View {
        GeometryReader { proxy in
            Path { path in
                for step in 1...2 {
                    let x = proxy.size.width * CGFloat(step) / 3, y = proxy.size.height * CGFloat(step) / 3
                    path.move(to: CGPoint(x: x, y: 0))
                    path.addLine(to: CGPoint(x: x, y: proxy.size.height))
                    path.move(to: CGPoint(x: 0, y: y))
                    path.addLine(to: CGPoint(x: proxy.size.width, y: y))
                }
            }
            .stroke(ReportPalette.gray.opacity(0.45), style: StrokeStyle(lineWidth: 0.6, dash: [3, 3]))
        }
        .accessibilityHidden(true)
    }
}
