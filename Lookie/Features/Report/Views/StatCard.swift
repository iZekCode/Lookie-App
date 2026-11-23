//
//  StatCard.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 10/11/26.
//

import SwiftUI

// One number of the overall page: an icon and a title over a big value, on a soft blue card; the notes live in the PDF.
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
        ReportCard(padding: 28, radius: 32, tinted: true) {
            VStack(alignment: .leading, spacing: 28 * scale) {
                HStack(spacing: 20 * scale) {
                    Image(systemName: Self.symbol(for: icon))
                        .reportFont(size: 28 * scale, weight: .regular)
                        .frame(width: 44 * scale)
                        .accessibilityHidden(true)
                    Text(title)
                        .reportFont(size: 34 * scale, weight: .bold)
                        .wrapsAtLargeText()
                        .minimumScaleFactor(0.7)
                }
                .foregroundStyle(ReportColors.ink)
                HStack(alignment: .firstTextBaseline, spacing: 20 * scale) {
                    ForEach(value) { part in
                        Text(part.text)
                            .reportFont(size: (part.isUnit ? 34 : 72) * scale, weight: part.isUnit ? .medium : .semibold)
                            .foregroundStyle(part.isUnit ? ReportColors.gray : ReportColors.blueText)
                    }
                }
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(title)
        .accessibilityValue(spokenValue)
    }

    static func symbol(for icon: String) -> String {
        switch icon {
        case "reportCalendarCard": "calendar"
        case "reportClock": "clock"
        case "reportEye": "eye"
        default: "gamecontroller"
        }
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
}
