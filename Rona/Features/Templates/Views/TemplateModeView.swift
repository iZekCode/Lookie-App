//
//  TemplateModeView.swift
//  Rona
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import SwiftUI

// First step of the picker: two slices of tree trunk, a free canvas or a picture to trace. Sizes follow the Figma frame, 1561 points wide.
struct TemplateModeView: View {
    let scale: CGFloat
    let onFree: () -> Void
    let onTemplate: () -> Void

    var body: some View {
        ZStack(alignment: .topLeading) {
            slice("woodSliceFree", title: "Bebas", origin: CGPoint(x: 139, y: 269), size: CGSize(width: 592, height: 744),
                  textCenter: CGPoint(x: 421, y: 806), action: onFree) {
                Image("iconPencil").resizable().frame(width: 330 * scale, height: 291.85 * scale)
                    .offset(x: (256 - 139) * scale, y: (431 - 269) * scale)
            }
            slice("woodSliceTemplate", title: "Template", origin: CGPoint(x: 837, y: 270), size: CGSize(width: 585, height: 735),
                  textCenter: CGPoint(x: 1131, y: 811), action: onTemplate) {
                Image("iconStar").resizable().frame(width: 314.3 * scale, height: 299.4 * scale)
                    .offset(x: (973.8 - 837) * scale, y: (398 - 270) * scale)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private func slice<Art: View>(_ image: String, title: LocalizedStringKey, origin: CGPoint, size: CGSize, textCenter: CGPoint,
                                  action: @escaping () -> Void, @ViewBuilder art: () -> Art) -> some View {
        Button(action: action) {
            ZStack(alignment: .topLeading) {
                Image(image).resizable().frame(width: size.width * scale, height: size.height * scale)
                art()
                Text(title)
                    .font(Theme.signFont(size: Theme.FontSize.display * scale))
                    .foregroundStyle(Theme.signInk)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .frame(width: 320 * scale, height: 112 * scale)
                    .offset(x: (textCenter.x - 160 - origin.x) * scale, y: (textCenter.y - 56 - origin.y) * scale)
            }
            .frame(width: size.width * scale, height: size.height * scale, alignment: .topLeading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.tapSound)
        .accessibilityLabel(title)
        .offset(x: origin.x * scale, y: origin.y * scale)
    }
}

#Preview(traits: .landscapeLeft) {
    GeometryReader { proxy in
        ZStack {
            TreehouseBackdrop(blur: 2, dim: 0.5)
            TemplateModeView(scale: proxy.size.width / 1561, onFree: {}, onTemplate: {})
        }
    }
}
