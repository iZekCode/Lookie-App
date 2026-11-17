//
//  TemplateModeView.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import SwiftUI

// First step of the picker: two tall frames on the wall, a free canvas or a picture to trace; touch a frame to pick it. Sizes follow the 1561-point wide screen.
struct TemplateModeView: View {
    let stage: WallStage
    let onFree: () -> Void
    let onTemplate: () -> Void

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .topLeading) {
                choice("free", title: "Bebas", art: "iconPencil", artRatio: 291.85 / 330, size: proxy.size, action: onFree)
                choice("template", title: "Template", art: "iconStar", artRatio: 299.4 / 314.3, size: proxy.size, action: onTemplate)
            }
            .frame(width: proxy.size.width, height: proxy.size.height, alignment: .topLeading)
        }
        .onAppear { stage.show(TemplateModeLayout.frames) }
    }

    private func choice(_ id: String, title: LocalizedStringKey, art: String, artRatio: CGFloat, size: CGSize, action: @escaping () -> Void) -> some View {
        let uv = stage.rect(of: id)
        let rect = CGRect(x: uv.minX * size.width, y: uv.minY * size.height, width: uv.width * size.width, height: uv.height * size.height)
        let fontScale = size.width / 1561
        return Button(action: action) {
            VStack(spacing: rect.width * 0.08) {
                Image(decorative: art).resizable().scaledToFit().frame(width: rect.width * 0.62, height: rect.width * 0.62 * artRatio)
                Text(title)
                    .font(Theme.signFont(size: Theme.FontSize.title * fontScale))
                    .foregroundStyle(.black)
                    .boldened(.black, by: 1.2 * fontScale)
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
            }
            .frame(width: rect.width, height: rect.height)
            .contentShape(Rectangle())
        }
        .buttonStyle(.tapSound)
        .accessibilityLabel(title)
        .position(x: rect.midX, y: rect.midY)
    }
}

#Preview(traits: .landscapeLeft) {
    WallBackground(clock: RoomClock(), loader: AppServices.shared.galleryRoom) { stage in
        TemplateModeView(stage: stage, onFree: {}, onTemplate: {})
    }
}
