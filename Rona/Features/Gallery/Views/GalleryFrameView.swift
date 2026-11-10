//
//  GalleryFrameView.swift
//  Rona
//
//  Created by Filbert Naldo Wijaya on 09/11/26.
//

import SwiftUI

// One painting in a light wooden frame on the wall; it fills the frame, so a 16 by 10 painting loses a sliver at the sides. Tap to open it.
struct GalleryFrameView: View {
    let painting: Painting
    let slot: GalleryFrameSlot
    let scale: CGFloat
    let thumbnails: GalleryThumbnails
    let open: () -> Void

    @State private var image: UIImage?

    var body: some View {
        let width = slot.width * scale
        let height = width * GalleryWall.frameAspect
        let area = FigureFrameShape.pictureArea
        ZStack(alignment: .topLeading) {
            FigureFrame(width: width) {
                if let image {
                    Image(uiImage: image).resizable().scaledToFill()
                }
            }
            .shadow(color: .black.opacity(0.25), radius: 5.333 * scale, x: 6.667 * scale, y: 6.667 * scale)
            if GalleryTile(painting).hasStar {
                Image(systemName: "star.fill")
                    .font(.system(size: 34 * scale, weight: .bold))
                    .foregroundStyle(.yellow)
                    .shadow(color: .black.opacity(0.4), radius: 3, y: 2)
                    .offset(x: width * area.minX + 12 * scale, y: height * area.minY + 12 * scale)
            }
        }
        .frame(width: width, height: height)
        .rotationEffect(.degrees(slot.degrees))
        .contentShape(Rectangle())
        .onTapGesture(perform: open)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Buka lukisan")
        .accessibilityAddTraits(.isButton)
        .task(id: painting.id) {
            image = await thumbnails.image(for: painting.id, maxPixels: GalleryThumbnails.gridPixels)
        }
    }
}
