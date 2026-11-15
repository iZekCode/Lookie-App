//
//  TemplatePreviewPopup.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 12/11/26.
//

import SwiftUI

// A big look at one picture from the grid, with a round wood "close" button and a "Mulai melukis" sign; the page behind is blurred by the page that shows this. Sizes follow the Figma frame, 1561 points wide.
struct TemplatePreviewPopup: View {
    let design: TemplateDesign
    let scale: CGFloat
    let onStart: () -> Void
    let onClose: () -> Void

    private static let frameSize = CGSize(width: 1260, height: 820)
    private static let borderColor = Color(red: 0.941, green: 0.824, blue: 0.667)

    var body: some View {
        ZStack {
            Color.black.opacity(0.25)
                .contentShape(Rectangle())
                .onTapGesture(perform: onClose)
            picture
            WoodSliceButton(scale: scale, symbol: "xmark", label: "Tutup", action: onClose)
                .offset(x: 619 * scale, y: -390.5 * scale)
            PaperButton(title: "Mulai melukis", scale: scale, wide: true, action: onStart)
                .offset(x: 531 * scale, y: 469 * scale)
        }
    }

    private var picture: some View {
        let border = 12 * scale
        return TemplateSketchView(design: design)
            .padding(36 * scale)
            .frame(width: Self.frameSize.width * scale, height: Self.frameSize.height * scale)
            .background(Color.white)
            .overlay(Rectangle().strokeBorder(Self.borderColor, lineWidth: border))
            .shadow(color: .black.opacity(0.25), radius: 14.9 * scale, x: 10 * scale, y: 10 * scale)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(LocalizedStringKey(design.title))
    }
}

#Preview(traits: .landscapeLeft) {
    GeometryReader { proxy in
        ZStack {
            WallBackdrop(size: proxy.size, showsFloor: false).blur(radius: 5.4)
            TemplatePreviewPopup(design: TemplateCatalog.all[0], scale: proxy.size.width / 1561, onStart: {}, onClose: {})
        }
    }
    .ignoresSafeArea()
}
