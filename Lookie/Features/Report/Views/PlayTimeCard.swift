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
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        ReportCard(padding: 24, tinted: true) {
            VStack(alignment: .leading, spacing: 14 * scale) {
                HStack(spacing: 12 * scale) {
                    Image(systemName: "clock")
                        .scaledFont(size: 32 * scale, weight: .regular)
                        .accessibilityHidden(true)
                    Text("Total waktu bermain")
                        .scaledFont(size: 32 * scale, weight: .semibold)
                        .wrapsAtLargeText()
                        .minimumScaleFactor(0.7)
                }
                .foregroundStyle(ReportColors.ink)
                HStack(alignment: .firstTextBaseline, spacing: 16 * scale) {
                    Text(minutes)
                        .scaledFont(size: 76 * scale, weight: .medium)
                    Text("Menit")
                        .scaledFont(size: 30 * scale, weight: .regular)
                    Spacer(minLength: 0)
                    if !typeSize.isAccessibilitySize {
                        Image(systemName: "gamecontroller")
                            .scaledFont(size: 54 * scale, weight: .regular)
                            .foregroundStyle(ReportColors.blue)
                            .accessibilityHidden(true)
                    }
                }
                .foregroundStyle(ReportColors.blueText)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Total waktu bermain")
        .accessibilityValue(minutes == "—" ? "Belum ada" : "\(minutes) menit")
    }

    // Under a minute still shows 1, so a short picture never reads as nothing.
    private var minutes: String {
        guard let seconds, seconds > 0 else { return "—" }
        return "\(max(1, Int((seconds / 60).rounded())))"
    }
}
