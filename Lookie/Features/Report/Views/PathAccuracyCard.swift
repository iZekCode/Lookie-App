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
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        ReportCard(padding: 24, tinted: true) {
            VStack(alignment: .leading, spacing: 14 * scale) {
                HStack(spacing: 12 * scale) {
                    Image(systemName: "scribble")
                        .scaledFont(size: 32 * scale, weight: .regular)
                        .accessibilityHidden(true)
                    Text("Ketepatan garis")
                        .scaledFont(size: 32 * scale, weight: .semibold)
                        .wrapsAtLargeText()
                        .minimumScaleFactor(0.7)
                }
                .foregroundStyle(ReportColors.ink)
                HStack(alignment: .firstTextBaseline, spacing: 16 * scale) {
                    Text(percent)
                        .scaledFont(size: 76 * scale, weight: .medium)
                    if accuracy != nil {
                        Text("%")
                            .scaledFont(size: 30 * scale, weight: .regular)
                    }
                    Spacer(minLength: 0)
                    if !typeSize.isAccessibilitySize {
                        Image(systemName: "scope")
                            .scaledFont(size: 54 * scale, weight: .regular)
                            .foregroundStyle(ReportColors.blue)
                            .accessibilityHidden(true)
                    }
                }
                .foregroundStyle(ReportColors.blueText)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Ketepatan garis")
        .accessibilityValue(accuracy == nil ? "Belum ada" : "\(percent) persen")
    }

    private var percent: String {
        guard let accuracy else { return "—" }
        return "\(Int((min(max(accuracy, 0), 1) * 100).rounded()))"
    }
}
