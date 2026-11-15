//
//  PDFRomChart.swift
//  Lookie
//
//  Created by Rizki Laeli on 12/11/26.
//

import SwiftUI

// The highest arm lift over time for both arms in one chart, drawn by hand so it stays sharp on paper.
struct PDFRomChart: View {
    let points: [OverallReport.RomPoint]
    let oneDay: Bool

    private static let labelWidth: CGFloat = 34
    private static let labelHeight: CGFloat = 16

    private var values: [Double] { points.flatMap { [$0.left, $0.right].compactMap { $0 } } }
    private var ticks: [Double] { RomAxis.ticks(for: values) }

    var body: some View {
        PDFBox(title: "Perkembangan ROM") {
            if values.isEmpty {
                Text("Belum ada data ROM di rentang ini")
                    .font(ReportFont.make(14))
                    .foregroundStyle(ReportPalette.gray)
            } else {
                legend
                GeometryReader { proxy in chart(in: proxy.size) }
                    .frame(minHeight: 100, maxHeight: 190)
            }
        }
    }

    private var legend: some View {
        HStack(spacing: 14) {
            key("Kanan", color: ReportPalette.rightHand)
            key("Kiri", color: ReportPalette.leftHand)
        }
    }

    private func key(_ title: LocalizedStringKey, color: Color) -> some View {
        HStack(spacing: 4) {
            Circle().fill(color).frame(width: 7, height: 7)
            Text(title).font(.system(size: 9.5)).foregroundStyle(.black)
        }
    }

    // MARK: Drawing

    private func chart(in size: CGSize) -> some View {
        let plot = CGRect(x: Self.labelWidth, y: 6, width: size.width - Self.labelWidth - 8, height: size.height - Self.labelHeight - 10)
        let lines = ticks
        let low = lines.first ?? 0, high = max(lines.last ?? 1, low + 1)
        let dates = Array(Set(points.map(\.at))).sorted()
        let first = dates.first ?? Date(), last = dates.last ?? Date()

        func x(_ date: Date) -> CGFloat {
            guard last > first else { return plot.midX }
            return plot.minX + plot.width * CGFloat(date.timeIntervalSince(first) / last.timeIntervalSince(first))
        }
        func y(_ degrees: Double) -> CGFloat { plot.maxY - plot.height * CGFloat((degrees - low) / (high - low)) }

        return ZStack(alignment: .topLeading) {
            Path { path in
                for line in lines {
                    path.move(to: CGPoint(x: plot.minX, y: y(line)))
                    path.addLine(to: CGPoint(x: plot.maxX, y: y(line)))
                }
            }
            .stroke(ReportPalette.border, lineWidth: 0.6)
            Rectangle().stroke(ReportPalette.border, lineWidth: 0.6)
                .frame(width: plot.width, height: plot.height)
                .offset(x: plot.minX, y: plot.minY)

            ForEach(lines, id: \.self) { line in
                Text("\(Int(line))°")
                    .font(.system(size: 8.5))
                    .foregroundStyle(ReportPalette.green)
                    .frame(width: Self.labelWidth - 4, alignment: .trailing)
                    .position(x: (Self.labelWidth - 4) / 2, y: y(line))
            }
            ForEach(labelDates(dates), id: \.self) { date in
                Text(date, format: oneDay ? .dateTime.hour().minute() : .dateTime.day().month(.abbreviated))
                    .font(.system(size: 8.5))
                    .foregroundStyle(ReportPalette.green)
                    .fixedSize()
                    .position(x: min(max(x(date), plot.minX + 14), plot.maxX - 14), y: plot.maxY + 9)
            }
            ForEach([Side.right, .left], id: \.self) { side in
                series(side, x: x, y: y)
            }
        }
    }

    private func series(_ side: Side, x: @escaping (Date) -> CGFloat, y: @escaping (Double) -> CGFloat) -> some View {
        let color = side == .left ? ReportPalette.leftHand : ReportPalette.rightHand
        let runs = OverallReport.romRuns(points, side: side)
        return ZStack {
            ForEach(runs.indices, id: \.self) { index in
                Path { path in
                    for (i, point) in runs[index].enumerated() {
                        guard let degrees = side == .left ? point.left : point.right else { continue }
                        let spot = CGPoint(x: x(point.at), y: y(degrees))
                        if i == 0 { path.move(to: spot) } else { path.addLine(to: spot) }
                    }
                }
                .stroke(color, lineWidth: 1.4)
            }
            ForEach(runs.flatMap { $0 }, id: \.at) { point in
                if let degrees = side == .left ? point.left : point.right {
                    Circle().fill(color).frame(width: 5, height: 5).position(x: x(point.at), y: y(degrees))
                }
            }
        }
    }

    // One label under every day when there are few, else about six evenly spread.
    private func labelDates(_ dates: [Date]) -> [Date] {
        guard dates.count > 7 else { return dates }
        let step = Double(dates.count - 1) / 5
        return (0...5).map { dates[Int((Double($0) * step).rounded())] }
    }
}
