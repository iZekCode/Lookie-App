//
//  ReportTopRow.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 10/11/26.
//

import SwiftUI

// A section title (with an optional line under it) and its buttons on the right; when Larger Text leaves no room, the buttons drop under the title.
struct ReportTopRow<Buttons: View>: View {
    @Environment(\.reportScale) private var scale
    let title: LocalizedStringKey
    var subtitle: String?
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
        VStack(alignment: .leading, spacing: 4 * scale) {
            Text(title)
                .scaledFont(size: 52 * scale, weight: .bold)
                .foregroundStyle(ReportColors.ink)
                .accessibilityAddTraits(.isHeader)
            if let subtitle {
                Text(subtitle)
                    .scaledFont(size: 28 * scale, weight: .regular)
                    .foregroundStyle(ReportColors.slate)
            }
        }
    }
}
