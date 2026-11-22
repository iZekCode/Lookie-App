//
//  TemplatePreviewPopup.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 12/11/26.
//

import SwiftUI

// A big look at one picture from the grid: the wall goes dim and one frame comes close to the camera, with a glass "close" button, a glass "Mulai melukis" sign, and a "delete" button at the top left for pictures a child made; touching the picture starts painting too. Sizes follow the 1561-point wide screen.
struct TemplatePreviewPopup: View {
    let stage: WallStage
    let design: TemplateDesign
    let scale: CGFloat
    var onDelete: (() -> Void)?
    let onStart: () -> Void
    let onClose: () -> Void

    @Environment(\.onButtonPress) private var onButtonPress

    private static let startHeight: CGFloat = 110
    private static let startGap: CGFloat = 25
    private static let depth: Float = 3.2
    private static let frameScale: Float = 1.3

    var body: some View {
        GeometryReader { proxy in
            let size = proxy.size
            let uv = stage.popupRect
            let rect = CGRect(x: uv.minX * size.width, y: uv.minY * size.height, width: uv.width * size.width, height: uv.height * size.height)
            ZStack(alignment: .topLeading) {
                Color.clear
                    .contentShape(Rectangle())
                    .onTapGesture(perform: onClose)
                    .accessibilityHidden(true)
                Color.clear
                    .frame(width: rect.width, height: rect.height)
                    .contentShape(Rectangle())
                    .onTapGesture {
                        onButtonPress()
                        onStart()
                    }
                    .position(x: rect.midX, y: rect.midY)
                    .accessibilityHidden(true)
                GlassIconButton(symbol: "xmark", label: "Tutup", action: onClose)
                    .position(x: rect.maxX, y: rect.minY)
                if let onDelete {
                    GlassIconButton(symbol: "trash", label: "Hapus", action: onDelete)
                        .position(x: rect.minX, y: rect.minY)
                }
                GlassButton(title: "Mulai melukis", width: 280 * scale, height: Self.startHeight * scale, action: onStart)
                    .accessibilityHint(Text(verbatim: design.title))
                    .position(x: rect.midX, y: rect.maxY + (Self.startGap + Self.startHeight / 2) * scale)
            }
            .frame(width: size.width, height: size.height, alignment: .topLeading)
        }
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(.isModal)
        .accessibilityAction(.escape, onClose)
        .onAppear {
            AccessibilityNotification.ScreenChanged(nil).post()
            stage.dim(0.55)
            stage.showPopup(WallFrame(id: "popup", center: [0, stage.eyeHeight], scale: Self.frameScale, shape: .landscape),
                            depth: Self.depth)
            stage.setPopupPaper(SketchTexture.image(for: design))
        }
        .onDisappear {
            stage.showPopup(nil)
            stage.dim(nil)
        }
    }
}

#Preview(traits: .landscapeLeft) {
    WallBackground(clock: RoomClock(), loader: AppServices.shared.galleryRoom) { stage in
        TemplatePreviewPopup(stage: stage, design: TemplateCatalog.all[0], scale: 1, onStart: {}, onClose: {})
    }
}
