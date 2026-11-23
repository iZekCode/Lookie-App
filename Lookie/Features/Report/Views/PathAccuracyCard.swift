//
//  PathAccuracyCard.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 23/11/26.
//

import SwiftUI

// How well the child's paint followed the outline of the picture, as a percentage.
struct PathAccuracyCard: View {
    @Environment(\.reportScale) private var scale
    let accuracy: Double?
    @State private var explaining = false

    var body: some View {
        ReportCard(padding: 22, radius: 20, stretches: true) {
            VStack(alignment: .leading, spacing: 24 * scale) {
                HStack(spacing: 16 * scale) {
                    Text("Ketepatan Garis")
                        .scaledFont(size: 28 * scale, weight: .bold)
                        .foregroundStyle(ReportColors.ink)
                        .wrapsAtLargeText()
                        .minimumScaleFactor(0.7)
                        .accessibilityAddTraits(.isHeader)
                    Button { explaining = true } label: {
                        Image(systemName: "info.circle").scaledFont(size: 25 * scale, weight: .regular)
                            .foregroundStyle(ReportColors.blueText)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Apa itu ketepatan garis")
                    .popover(isPresented: $explaining) {
                        Text("Menunjukkan seberapa rapi anak mewarnai sesuai garis pada gambar")
                            .scaledFont(size: 22 * scale)
                            .padding(20 * scale)
                            .fixedSize(horizontal: false, vertical: true)
                            .frame(maxWidth: 420 * scale)
                    }
                }
                HStack(alignment: .firstTextBaseline, spacing: 10 * scale) {
                    Text(percent)
                        .scaledFont(size: 72 * scale, weight: .semibold)
                        .foregroundStyle(ReportColors.blueText)
                    if accuracy != nil {
                        Text("%")
                            .scaledFont(size: 28 * scale, weight: .semibold)
                            .foregroundStyle(ReportColors.slate)
                    }
                }
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .frame(maxWidth: .infinity)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Ketepatan Garis")
        .accessibilityValue(accuracy == nil ? "Belum ada" : "\(percent) persen")
    }

    private var percent: String {
        guard let accuracy else { return "—" }
        return "\(Int((min(max(accuracy, 0), 1) * 100).rounded()))"
    }
}
