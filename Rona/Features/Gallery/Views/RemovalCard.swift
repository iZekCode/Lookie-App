//
//  RemovalCard.swift
//  Rona
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import SwiftUI

// The question before a painting goes away: the picture, a big green keep button and a red remove button.
struct RemovalCard: View {
    let stage: GalleryStage

    @State private var image: UIImage?

    var body: some View {
        ZStack {
            Color.black.opacity(0.35).ignoresSafeArea()
                .onTapGesture { stage.cancelRemoval() }
            VStack(spacing: 24) {
                Text("Hapus lukisan ini?")
                    .font(.system(size: 36, weight: .black, design: .rounded))
                    .foregroundStyle(Theme.ink)
                ZStack {
                    Color.white
                    if let image { Image(uiImage: image).resizable().scaledToFit() }
                }
                .frame(width: 320, height: 240)
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                .shadow(color: .black.opacity(0.15), radius: 8, y: 4)
                HStack(spacing: 24) {
                    BigButton(title: "Simpan", symbol: "heart.fill", tint: .green) { stage.cancelRemoval() }
                    BigButton(title: "Hapus", symbol: "trash.fill", tint: .red) {
                        Task { await stage.confirmRemoval() }
                    }
                }
            }
            .padding(36)
            .background(Theme.sunlight, in: RoundedRectangle(cornerRadius: Theme.bigRadius, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: Theme.bigRadius, style: .continuous).stroke(.white, lineWidth: 4))
        }
        .task(id: stage.removal.pending) {
            guard let id = stage.removal.pending else { return }
            image = await stage.thumbnails.image(for: id, maxPixels: GalleryThumbnails.gridPixels)
        }
    }
}
