//
//  PlayTimeCard.swift
//  Rona
//
//  Created by Filbert Naldo Wijaya on 10/11/26.
//

import SwiftUI

// How long the child painted this picture, in minutes.
struct PlayTimeCard: View {
    @Environment(\.reportScale) private var scale
    let seconds: TimeInterval?

    var body: some View {
        ReportCard(padding: 18) {
            ZStack(alignment: .trailing) {
                VStack(alignment: .leading, spacing: 66 * scale) {
                    Text("Total waktu bermain")
                        .font(ReportFont.make(34 * scale, .bold))
                        .foregroundStyle(.black)
                    HStack(alignment: .firstTextBaseline, spacing: 24 * scale) {
                        Text(minutes)
                            .font(ReportFont.make(72 * scale, .medium))
                        Text("Menit")
                            .font(ReportFont.make(22 * scale, .medium))
                    }
                    .foregroundStyle(.black)
                }
                .frame(maxWidth: .infinity, minHeight: 270 * scale, alignment: .topLeading)
                Image("reportController").resizable().scaledToFit()
                    .frame(width: 112 * scale, height: 112 * scale)
                    .padding(.trailing, 20 * scale)
            }
        }
        .frame(height: 310 * scale)
    }

    // Under a minute still shows 1, so a short picture never reads as nothing.
    private var minutes: String {
        guard let seconds, seconds > 0 else { return "—" }
        return "\(max(1, Int((seconds / 60).rounded())))"
    }
}
