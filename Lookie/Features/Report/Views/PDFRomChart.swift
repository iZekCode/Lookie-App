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

    private static let labelWidth = pdfPx(70)
    private static let labelHeight = pdfPx(40)

    private var values: [Double] { points.flatMap { [$0.left, $0.right].compactMap { $0 } } }
    private var ticks: [Double] { RomAxis.ticks(for: values) }

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: pdfPx(32), style: .continuous)
        VStack(alignment: .leading, spacing: pdfPx(12)) {
            HStack {
                Text("Perkembangan Range of Motion (ROM)")
                    .font(ReportFonts.font(pdfPx(34), .bold))
                    .foregroundStyle(ReportColors.ink)
                Spacer()
                legend
            }
            if values.isEmpty {
                Text("Belum ada data ROM di rentang ini")
                    .font(ReportFonts.font(pdfPx(28)))
                    .foregroundStyle(ReportColors.gray)
            } else {
                GeometryReader { proxy in chart(in: proxy.size) }
                    .frame(height: pdfPx(320))
            }
        }
        .padding(.top, pdfPx(24))
        .padding(.bottom, pdfPx(11))
        .padding(.leading, pdfPx(32))
        .padding(.trailing, pdfPx(39))
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .background(shape.fill(Color.white))
        .overlay(shape.stroke(ReportColors.line, lineWidth: pdfPx(1.5)))
    }

    private var legend: some View {
        HStack(spacing: pdfPx(20)) {
            key("Kiri", color: ReportColors.blue, text: ReportColors.blueText)
            key("Kanan", color: ReportColors.orange, text: ReportColors.orangeText)
        }
    }

    private func key(_ title: LocalizedStringKey, color: Color, text: Color) -> some View {
        HStack(spacing: pdfPx(16)) {
            Circle().fill(color).frame(width: pdfPx(16), height: pdfPx(16))
            Text(title).font(ReportFonts.font(pdfPx(28), .semibold)).foregroundStyle(text)
        }
    }

    // MARK: Drawing

    private func chart(in size: CGSize) -> some View {
        let plot = CGRect(x: Self.labelWidth, y: pdfPx(14), width: size.width - Self.labelWidth - pdfPx(20), height: size.height - Self.labelHeight - pdfPx(24))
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
            .stroke(ReportColors.line, lineWidth: pdfPx(1.5))
            Rectangle().stroke(ReportColors.line, lineWidth: pdfPx(1.5))
                .frame(width: plot.width, height: plot.height)
                .offset(x: plot.minX, y: plot.minY)

            ForEach(lines, id: \.self) { line in
                Text("\(Int(line))°")
                    .font(ReportFonts.font(pdfPx(22)))
                    .foregroundStyle(ReportColors.ink)
                    .frame(width: Self.labelWidth - pdfPx(10), alignment: .trailing)
                    .position(x: (Self.labelWidth - pdfPx(10)) / 2, y: y(line))
            }
            ForEach(labelDates(dates), id: \.self) { date in
                Text(date, format: oneDay ? .dateTime.hour().minute() : .dateTime.day().month(.abbreviated))
                    .font(ReportFonts.font(pdfPx(22)))
                    .foregroundStyle(ReportColors.ink)
                    .fixedSize()
                    .position(x: min(max(x(date), plot.minX + pdfPx(30)), plot.maxX - pdfPx(30)), y: plot.maxY + pdfPx(22))
            }
            ForEach([Side.right, .left], id: \.self) { side in
                series(side, x: x, y: y)
            }
        }
    }

    private func series(_ side: Side, x: @escaping (Date) -> CGFloat, y: @escaping (Double) -> CGFloat) -> some View {
        let color = side == .left ? ReportColors.blue : ReportColors.orange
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
                .stroke(color, lineWidth: pdfPx(3))
            }
            ForEach(runs.flatMap { $0 }, id: \.at) { point in
                if let degrees = side == .left ? point.left : point.right {
                    Circle().fill(color).frame(width: pdfPx(10), height: pdfPx(10)).position(x: x(point.at), y: y(degrees))
                }
            }
        }
    }

    private func labelDates(_ dates: [Date]) -> [Date] {
        guard dates.count > 7 else { return dates }
        let step = Double(dates.count - 1) / 5
        return (0...5).map { dates[Int((Double($0) * step).rounded())] }
    }
}
