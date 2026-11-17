//
//  TemplateModeView.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import SwiftUI

// First step of the picker: two glass cards in the middle of the wall, a free canvas or a picture to trace. Card sizes follow the 1338-point wide Figma frame of "Buat Sendiri".
struct TemplateModeView: View {
    let stage: WallStage
    let onFree: () -> Void
    let onTemplate: () -> Void

    var body: some View {
        GeometryReader { proxy in
            let unit = proxy.size.width / 1338
            HStack(spacing: 120 * unit) {
                MakerChoiceCard(title: "Bebas", detail: "Lukis apa saja\ndi kanvas kosong.", scale: unit, action: onFree) {
                    Image(systemName: "pencil").resizable().scaledToFit().foregroundStyle(.black)
                }
                MakerChoiceCard(title: "Template", detail: "Pilih gambar lalu\nikuti garisnya.", scale: unit, action: onTemplate) {
                    Image(systemName: "star").resizable().scaledToFit().foregroundStyle(.black)
                }
            }
            .position(x: proxy.size.width / 2, y: proxy.size.height / 2)
        }
        .onAppear { stage.show([]) }
    }
}

#Preview(traits: .landscapeLeft) {
    WallBackground(clock: RoomClock(), loader: AppServices.shared.galleryRoom) { stage in
        TemplateModeView(stage: stage, onFree: {}, onTemplate: {})
    }
}
