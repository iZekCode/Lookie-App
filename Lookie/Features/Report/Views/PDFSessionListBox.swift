//
//  PDFSessionListBox.swift
//  Lookie
//
//  Created by Rizki Laeli on 12/11/26.
//

import SwiftUI

// The paintings of one day in the order they were made, each with its time and how long it took.
struct PDFSessionListBox: View {
    struct Item: Identifiable {
        let number: Int
        let at: Date
        // Nil for a painting made by touch.
        let duration: TimeInterval?

        var id: Int { number }
    }

    let items: [Item]
    let calendar: Calendar

    // How many paintings fit in the box under the day's numbers; a bigger day lists them on a page of their own.
    static let inlineLimit = 6
    // The most a page of their own shows; an even bigger day ends with "and so many more".
    static let pageLimit = 60

    var maxItems = inlineLimit

    var body: some View {
        PDFBox(title: "Daftar lukisan") {
            let shown = Array(items.prefix(maxItems))
            ForEach(Array(stride(from: 0, to: shown.count, by: 3)), id: \.self) { start in
                HStack(alignment: .top, spacing: 8) {
                    ForEach(0..<3, id: \.self) { offset in
                        if start + offset < shown.count {
                            Text(verbatim: "\(shown[start + offset].number). \(PDFFormat.time(shown[start + offset].at, calendar: calendar)) · \(detail(shown[start + offset]))")
                                .font(.system(size: 9.5))
                                .foregroundStyle(.black)
                                .lineLimit(1)
                                .minimumScaleFactor(0.8)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        } else {
                            Color.clear.frame(maxWidth: .infinity, maxHeight: 0)
                        }
                    }
                }
            }
            if items.count > maxItems {
                Text("dan \(items.count - maxItems) lukisan lainnya")
                    .font(.system(size: 10))
                    .foregroundStyle(ReportPalette.gray)
            }
        }
    }

    private func detail(_ item: Item) -> String {
        guard let duration = item.duration else { return String(localized: "tanpa data gerakan") }
        guard let minutes = PDFFormat.minutes(duration) else { return "—" }
        return String(localized: "\(minutes) menit")
    }
}
