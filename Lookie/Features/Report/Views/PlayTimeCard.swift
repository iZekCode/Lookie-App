//
//  PlayTimeCard.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 10/11/26.
//

import SwiftUI

// How long the child painted this picture, in minutes.
struct PlayTimeCard: View {
    @Environment(\.reportScale) private var scale
    let seconds: TimeInterval?

    var body: some View {
        ReportCard(padding: 22, radius: 20, stretches: true) {
            VStack(alignment: .leading, spacing: 24 * scale) {
                Text("Waktu Bermain")
                    .scaledFont(size: 28 * scale, weight: .bold)
                    .foregroundStyle(ReportColors.ink)
                    .wrapsAtLargeText()
                    .minimumScaleFactor(0.7)
                    .accessibilityAddTraits(.isHeader)
                HStack(alignment: .firstTextBaseline, spacing: 10 * scale) {
                    Text(minutes)
                        .scaledFont(size: 72 * scale, weight: .semibold)
                        .foregroundStyle(ReportColors.blueText)
                    Text("Menit")
                        .scaledFont(size: 28 * scale, weight: .semibold)
                        .foregroundStyle(ReportColors.slate)
                }
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .frame(maxWidth: .infinity)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Waktu Bermain")
        .accessibilityValue(minutes == "—" ? "Belum ada" : "\(minutes) menit")
    }

    private var minutes: String {
        guard let seconds, seconds > 0 else { return "—" }
        return "\(max(1, Int((seconds / 60).rounded())))"
    }
}
