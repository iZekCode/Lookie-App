//
//  TornSignButton.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 10/11/26.
//

import SwiftUI

// A cream torn-paper sign with a word and an arrow on it, for stepping between pages; `scale` turns Figma points into screen points.
struct TornSignButton: View {
    enum Arrow { case left, right }

    let title: LocalizedStringKey
    let arrow: Arrow
    var scale: CGFloat = 1
    let action: () -> Void
    @ScaledMetric(relativeTo: .largeTitle) private var growth: CGFloat = 1

    private var label: Text {
        switch arrow {
        case .left: Text(verbatim: "←") + Text(title)
        case .right: Text(title) + Text(verbatim: "→")
        }
    }

    static let size = CGSize(width: 286, height: 85)
    private static let textSize: CGFloat = 46.269

    var body: some View {
        let fontScale = scale
        let scale = fontScale * Theme.grown(growth)
        return Button(action: action) {
            ZStack {
                Image(decorative: "tornSign")
                    .resizable()
                    .frame(width: Self.size.width * scale, height: Self.size.height * scale)
                    .shadow(color: .black.opacity(0.25), radius: 2 * scale, x: 5 * scale, y: 5 * scale)
                label
                    .font(Theme.signFont(size: Self.textSize * fontScale))
                    .foregroundStyle(Theme.signInk)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .frame(width: 251 * scale)
                    .offset(x: -scale, y: -scale)
            }
            .frame(width: Self.size.width * scale, height: Self.size.height * scale)
            .frame(minHeight: Theme.minTap)
            .contentShape(Rectangle())
        }
        .buttonStyle(.tapSound)
        .accessibilityLabel(title)
    }
}

#Preview {
    HStack(spacing: 24) {
        TornSignButton(title: "Sebelumnya", arrow: .left) {}
        TornSignButton(title: "Selanjutnya", arrow: .right) {}
    }
    .padding()
    .background(.orange)
}
