//
//  PaperButton.swift
//  Rona
//
//  Created by Filbert Naldo Wijaya on 09/11/26.
//

import SwiftUI

// A cream paper sign you tap, with a short word on it; `scale` turns Figma points into screen points.
struct PaperButton: View {
    let title: LocalizedStringKey
    var scale: CGFloat = 1
    let action: () -> Void

    static let size = CGSize(width: 250, height: 95.5)

    var body: some View {
        Button(action: action) {
            ZStack(alignment: .topLeading) {
                Image("paperButton").resizable().frame(width: 259 * scale, height: 104.5 * scale)
                Text(title)
                    .font(Theme.signFont(size: Theme.FontSize.title * scale))
                    .foregroundStyle(Theme.signInk)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .frame(width: 210 * scale, height: Self.size.height * scale)
                    .offset(x: 20 * scale)
            }
            .frame(width: Self.size.width * scale, height: Self.size.height * scale, alignment: .topLeading)
            .frame(minHeight: Theme.minTap)
            .contentShape(Rectangle())
        }
        .buttonStyle(.tapSound)
    }
}

#Preview {
    PaperButton(title: "Simpan") {}
        .padding()
        .background(.gray)
}
