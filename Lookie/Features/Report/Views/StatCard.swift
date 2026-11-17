//
//  StatCard.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 10/11/26.
//

import SwiftUI

// One number of the overall page: an icon and a title, a big value, a green note and a grey line below.
struct StatCard: View {
    // A piece of the value: the number is big, a unit like "menit" is small.
    struct Part: Identifiable {
        let id = UUID()
        let text: String
        var isUnit = false
    }

    enum Trend {
        case up, down, none
    }

    @Environment(\.reportScale) private var scale
    let icon: String
    let title: LocalizedStringKey
    let value: [Part]
    var note: String?
    var trend: Trend = .none
    let caption: String

    var body: some View {
        ReportCard(padding: 20) {
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 9 * scale) {
                    Image(decorative: icon).resizable().scaledToFit().frame(width: 32 * scale, height: 32 * scale)
                    Text(title)
                        .font(ReportFont.make(34 * scale))
                        .foregroundStyle(.black)
                        .wrapsAtLargeText()
                        .minimumScaleFactor(0.7)
                }
                Spacer(minLength: 0)
                HStack(alignment: .firstTextBaseline, spacing: 8 * scale) {
                    ForEach(value) { part in
                        Text(part.text)
                            .font(ReportFont.make((part.isUnit ? 22 : 64) * scale))
                            .foregroundStyle(.black)
                    }
                }
                .padding(10 * scale)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                Spacer(minLength: 0)
                VStack(alignment: .leading, spacing: 4 * scale) {
                    if let note { badge(note) }
                    Text(caption)
                        .font(ReportFont.make(22 * scale))
                        .foregroundStyle(ReportPalette.gray)
                        .wrapsAtLargeText()
                        .minimumScaleFactor(0.7)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(minHeight: 310 * scale)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(title)
        .accessibilityValue(spokenValue)
    }

    private var spokenValue: String {
        var words = [value.map(\.text).joined(separator: " ")]
        if let note {
            switch trend {
            case .up: words.append("naik \(note)")
            case .down: words.append("turun \(note)")
            case .none: words.append(note)
            }
        }
        words.append(caption)
        return words.joined(separator: ", ")
    }

    private func badge(_ text: String) -> some View {
        HStack(spacing: 8 * scale) {
            if trend != .none {
                Image(decorative: "reportArrowUpRight").resizable().scaledToFit().frame(width: 24 * scale, height: 24 * scale)
                    .rotationEffect(.degrees(trend == .down ? 90 : 0))
            }
            Text(text)
                .font(ReportFont.make(24 * scale))
                .foregroundStyle(ReportPalette.green)
                .wrapsAtLargeText()
        }
        .padding(.horizontal, 8 * scale).padding(.vertical, 4 * scale)
        .background(ReportPalette.lime, in: Capsule())
    }
}
