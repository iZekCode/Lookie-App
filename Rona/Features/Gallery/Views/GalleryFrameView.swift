//
//  GalleryFrameView.swift
//  Rona
//
//  Created by Filbert Naldo Wijaya on 09/11/26.
//

import SwiftUI

// One painting in a dark wooden frame on the wall: tap to open it, hold to be asked about removing it.
struct GalleryFrameView: View {
    let painting: Painting
    let slot: GalleryFrameSlot
    let scale: CGFloat
    let thumbnails: GalleryThumbnails
    let open: () -> Void
    let remove: () -> Void

    @State private var image: UIImage?

    var body: some View {
        let width = slot.width * scale
        let height = width * GalleryWall.frameAspect
        ZStack(alignment: .topLeading) {
            Image("galleryFrame")
                .resizable()
                .frame(width: width, height: height)
            ZStack {
                Color.white
                if let image {
                    Image(uiImage: image).resizable().scaledToFit()
                }
            }
            .frame(width: width * 369 / 418, height: width * 254 / 418)
            .offset(x: width * 24 / 418, y: width * 31 / 418)
            if GalleryTile(painting).hasStar {
                Image(systemName: "star.fill")
                    .font(.system(size: 34 * scale, weight: .bold))
                    .foregroundStyle(.yellow)
                    .shadow(color: .black.opacity(0.4), radius: 3, y: 2)
                    .offset(x: width * 36 / 418, y: width * 42 / 418)
            }
        }
        .frame(width: width, height: height)
        .rotationEffect(.degrees(slot.degrees))
        .contentShape(Rectangle())
        .onTapGesture(perform: open)
        .onLongPressGesture(minimumDuration: 0.7, perform: remove)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Buka lukisan")
        .accessibilityAddTraits(.isButton)
        .task(id: painting.id) {
            image = await thumbnails.image(for: painting.id, maxPixels: GalleryThumbnails.gridPixels)
        }
    }
}
