//
//  MovementCard.swift
//  Rona
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import SwiftUI

// How far the arms moved that day: the best lift, the straightest elbow, the reach and the grip cycles, per hand.
struct MovementCard: View {
    let stats: DayReport.Stats

    var body: some View {
        ReportCard {
            VStack(alignment: .leading, spacing: 12) {
                Text("Jangkauan gerak")
                    .font(.system(size: 22, weight: .heavy, design: .rounded))
                    .foregroundStyle(Theme.ink)
                Text("Tertinggi saat lengan diangkat ke samping")
                    .font(.system(size: 16, weight: .semibold, design: .rounded))
                    .foregroundStyle(.secondary)
                HStack(spacing: 12) {
                    SideValue(side: .left, text: degrees(stats.highestROM[.left]))
                    SideValue(side: .right, text: degrees(stats.highestROM[.right]))
                }
                Divider()
                StatRow(title: "Siku paling lurus",
                        value: "Kiri \(degrees(stats.elbowExtension[.left])) · Kanan \(degrees(stats.elbowExtension[.right]))")
                StatRow(title: "Tangan di atas bahu",
                        value: "Kiri \(widths(stats.reachHeight[.left])) · Kanan \(widths(stats.reachHeight[.right]))")
                StatRow(title: "Luas jangkauan",
                        value: "Kiri \(area(stats.reachArea[.left])) · Kanan \(area(stats.reachArea[.right]))")
                StatRow(title: "Genggam dan buka tangan",
                        value: "Kiri \(stats.gripCycles[.left] ?? 0)x · Kanan \(stats.gripCycles[.right] ?? 0)x")
                if stats.maxTrunkLean > 15 {
                    Label("Badan condong untuk menjangkau (\(Int(stats.maxTrunkLean.rounded()))°)",
                          systemImage: "exclamationmark.triangle.fill")
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                        .foregroundStyle(.orange)
                }
                Text("Perkiraan 2D dari kamera depan, bukan pengukuran medis.")
                    .font(.system(size: 14, weight: .medium, design: .rounded))
                    .foregroundStyle(.secondary)
            }
        }
    }

    private func degrees(_ value: Double?) -> String {
        value.map { "\(Int($0.rounded()))°" } ?? "—"
    }

    private func widths(_ value: Double?) -> String {
        value.map { String(format: "%+.1f", $0) } ?? "—"
    }

    private func area(_ value: Double?) -> String {
        value.map { String(format: "%.1f", $0) } ?? "—"
    }
}

extension Side {
    // Colour and Indonesian name used on the report for each of the child's hands.
    var reportTint: Color { self == .left ? .teal : .pink }
    var reportName: LocalizedStringKey { self == .left ? "Kiri" : "Kanan" }
}

private struct SideValue: View {
    let side: Side
    let text: String

    var body: some View {
        VStack(spacing: 2) {
            Text(side.reportName)
                .font(.system(size: 16, weight: .bold, design: .rounded))
                .foregroundStyle(side.reportTint)
            Text(text)
                .font(.system(size: 40, weight: .black, design: .rounded))
                .foregroundStyle(Theme.ink)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(side.reportTint.opacity(0.12), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

private struct StatRow: View {
    let title: LocalizedStringKey
    let value: LocalizedStringKey

    var body: some View {
        HStack {
            Text(title).foregroundStyle(.secondary)
            Spacer()
            Text(value).foregroundStyle(Theme.ink)
        }
        .font(.system(size: 17, weight: .bold, design: .rounded))
    }
}
