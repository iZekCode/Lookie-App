//
//  GalleryTileView.swift
//  Rona
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import SwiftUI

// One painting in a white frame, with its day underneath and a star when it came from a template.
struct GalleryTileView: View {
    let tile: GalleryTile
    let thumbnails: GalleryThumbnails
    let removing: Bool

    @State private var image: UIImage?

    var body: some View {
        VStack(spacing: 8) {
            ZStack {
                Color.white
                if let image {
                    Image(uiImage: image).resizable().scaledToFit()
                } else {
                    ProgressView()
                }
            }
            .aspectRatio(16.0 / 10.0, contentMode: .fit)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .padding(8)
            .background(.white, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
            .shadow(color: .black.opacity(0.15), radius: 8, y: 4)
            .overlay(alignment: .topLeading) {
                if tile.hasStar {
                    Image(systemName: "star.fill")
                        .font(.system(size: 28, weight: .bold))
                        .foregroundStyle(.yellow)
                        .shadow(color: .black.opacity(0.35), radius: 3, y: 2)
                        .padding(14)
                }
            }
            .overlay(alignment: .topTrailing) {
                if removing {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 36))
                        .symbolRenderingMode(.palette)
                        .foregroundStyle(.white, .red)
                        .padding(10)
                }
            }
            Text(tile.paintedAt, format: .dateTime.day().month(.abbreviated))
                .font(.system(size: 18, weight: .bold, design: .rounded))
                .foregroundStyle(Theme.ink.opacity(0.7))
        }
        .task(id: tile.id) {
            image = await thumbnails.image(for: tile.id, maxPixels: GalleryThumbnails.gridPixels)
        }
    }
}
