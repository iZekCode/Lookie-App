//
//  ReportTopRow.swift
//  Lookie
//
//  Created by Rizki Laeli on 17/11/26.
//

import SwiftUI

// A section title with its buttons on the right; when Larger Text leaves no room, the buttons drop under the title.
struct ReportTopRow<Buttons: View>: View {
    @Environment(\.reportScale) private var scale
    let title: LocalizedStringKey
    @ViewBuilder let buttons: Buttons

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 16 * scale) {
                heading
                Spacer(minLength: 16 * scale)
                buttons
            }
            VStack(alignment: .leading, spacing: 16 * scale) {
                heading
                HStack(spacing: 16 * scale) { buttons }
            }
            VStack(alignment: .leading, spacing: 16 * scale) {
                heading
                buttons
            }
        }
    }

    private var heading: some View {
        Text(title)
            .scaledFont(size: 36 * scale, weight: .semibold)
            .foregroundStyle(ReportColors.ink)
            .accessibilityAddTraits(.isHeader)
    }
}
