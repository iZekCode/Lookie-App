//
//  DominanceCard.swift
//  Rona
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import SwiftUI

// Which hand did more of the painting, as one bar split between left and right.
struct DominanceCard: View {
    let stats: DayReport.Stats

    var body: some View {
        ReportCard {
            VStack(alignment: .leading, spacing: 12) {
                Text("Tangan yang dipakai")
                    .font(.system(size: 22, weight: .heavy, design: .rounded))
                    .foregroundStyle(Theme.ink)
                if stats.dominance.isEmpty {
                    Text("Waktu melukis belum tercatat")
                        .font(.system(size: 17, weight: .semibold, design: .rounded))
                        .foregroundStyle(.secondary)
                } else {
                    let left = stats.dominance[.left] ?? 0
                    let right = stats.dominance[.right] ?? 0
                    GeometryReader { geometry in
                        HStack(spacing: 0) {
                            Rectangle().fill(Side.left.reportTint.gradient).frame(width: geometry.size.width * left)
                            Rectangle().fill(Side.right.reportTint.gradient).frame(width: geometry.size.width * right)
                        }
                    }
                    .frame(height: 26)
                    .clipShape(Capsule())
                    .overlay(Capsule().stroke(.white, lineWidth: 2))
                    HStack {
                        Text("Kiri \(percent(left))").foregroundStyle(Side.left.reportTint)
                        Spacer()
                        Text("Kanan \(percent(right))").foregroundStyle(Side.right.reportTint)
                    }
                    .font(.system(size: 19, weight: .heavy, design: .rounded))
                }
            }
        }
    }

    private func percent(_ share: Double) -> String { "\(Int((share * 100).rounded()))%" }
}
