//
//  PaintingPickerStrip.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 10/11/26.
//

import SwiftUI

// The day's paintings in a row; the chosen one has an orange frame behind it, and tapping it again opens it full size.
struct PaintingPickerStrip: View {
    @Environment(\.reportScale) private var scale
    let stage: ReportStage
    let router: AppRouter

    var body: some View {
        let paintings = stage.dayPaintings
        HStack(spacing: 0) {
            ScrollViewReader { proxy in
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 24 * scale) {
                        ForEach(Array(paintings.enumerated()), id: \.element.id) { index, painting in
                            Button { tap(painting) } label: {
                                Thumbnail(painting: painting, stage: stage, chosen: painting.id == stage.selectedPaintingID)
                            }
                            .buttonStyle(.tapSound)
                            .accessibilityLabel(Text("Lukisan nomor \(index + 1)"))
                            .accessibilityHint(painting.id == stage.selectedPaintingID ? "Ketuk dua kali untuk membuka lukisan" : "Ketuk dua kali untuk memilih")
                            .accessibilityAddTraits(painting.id == stage.selectedPaintingID ? .isSelected : [])
                            .id(painting.id)
                        }
                    }
                    .padding(.vertical, 8 * scale)
                    .padding(.horizontal, 12 * scale)
                }
                .onChange(of: stage.selectedPaintingID) { _, id in
                    guard let id else { return }
                    withAnimation(.easeInOut(duration: 0.25)) { proxy.scrollTo(id, anchor: .center) }
                }
            }
        }
    }

    private func tap(_ painting: Painting) {
        if painting.id == stage.selectedPaintingID {
            router.go(Flow.open(painting.id, from: .report))
        } else {
            stage.selectPainting(painting.id)
        }
    }
}

private struct Thumbnail: View {
    @Environment(\.reportScale) private var scale
    let painting: Painting
    let stage: ReportStage
    let chosen: Bool
    @State private var image: CGImage?

    var body: some View {
        let width = 300 * scale
        let height = width * FigureFrameShape.pictureArea.height * FigureFrameShape.aspect / FigureFrameShape.pictureArea.width
        let shape = RoundedRectangle(cornerRadius: 20 * scale, style: .continuous)
        let picture = RoundedRectangle(cornerRadius: 12 * scale, style: .continuous)
        ZStack {
            Color.white
            if let image {
                Image(decorative: image, scale: 1).resizable().scaledToFill()
            }
        }
        .frame(width: width, height: height)
        .clipShape(picture)
        .overlay(picture.stroke(ReportColors.line, lineWidth: 1))
        .shadow(color: .black.opacity(0.25), radius: 4 * scale, x: 4 * scale, y: 4 * scale)
        .padding(10 * scale)
        .background(chosen ? ReportColors.orangeSoft : .clear, in: shape)
        .overlay(shape.stroke(chosen ? ReportColors.orange : .clear, lineWidth: 3))
        .contentShape(Rectangle())
        .task(id: painting.id) { image = await stage.thumbnail(for: painting.id) }
    }
}
