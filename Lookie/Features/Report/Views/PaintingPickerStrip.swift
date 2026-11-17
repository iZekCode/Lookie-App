//
//  PaintingPickerStrip.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 10/11/26.
//

import SwiftUI

// The day's paintings in a row; the chosen one has a green glow behind it, and tapping it again opens it full size.
struct PaintingPickerStrip: View {
    @Environment(\.reportScale) private var scale
    let stage: ReportStage
    let router: AppRouter

    var body: some View {
        let paintings = stage.dayPaintings
        HStack(spacing: 0) {
            arrow("reportPrev", step: -1, label: "Lukisan sebelumnya")
                .zIndex(1)
            ScrollViewReader { proxy in
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 24 * scale) {
                        ForEach(Array(paintings.enumerated()), id: \.element.id) { index, painting in
                            Button { tap(painting) } label: {
                                Thumbnail(painting: painting, stage: stage, chosen: painting.id == stage.selectedPaintingID)
                            }
                            .buttonStyle(.tapSound)
                            .accessibilityLabel(Text("Lukisan \(index + 1)"))
                            .accessibilityHint(painting.id == stage.selectedPaintingID ? "Ketuk dua kali untuk membuka lukisan" : "Ketuk dua kali untuk memilih")
                            .accessibilityAddTraits(painting.id == stage.selectedPaintingID ? .isSelected : [])
                            .id(painting.id)
                        }
                    }
                    .padding(.vertical, 8 * scale)
                    .padding(.horizontal, fade)
                }
                .mask { fadeMask }
                .onChange(of: stage.selectedPaintingID) { _, id in
                    guard let id else { return }
                    withAnimation(.easeInOut(duration: 0.25)) { proxy.scrollTo(id, anchor: .center) }
                }
            }
            // The row reaches under the arrows by a little less than the width of its fade, so the first and the last painting sit close to an arrow with room left for the fade.
            .padding(.horizontal, -(fade - 14 * scale))
            arrow("reportNext", step: 1, label: "Lukisan berikutnya")
                .zIndex(1)
        }
    }

    private var fade: CGFloat { 40 * scale }

    // The row fades out at both ends, so a painting that is cut off by the edge melts away instead of being chopped.
    private var fadeMask: some View {
        HStack(spacing: 0) {
            LinearGradient(colors: [.clear, .black], startPoint: .leading, endPoint: .trailing).frame(width: fade)
            Color.black
            LinearGradient(colors: [.black, .clear], startPoint: .leading, endPoint: .trailing).frame(width: fade)
        }
    }

    private func tap(_ painting: Painting) {
        if painting.id == stage.selectedPaintingID {
            router.go(Flow.open(painting.id, from: .report))
        } else {
            stage.selectPainting(painting.id)
        }
    }

    private func arrow(_ image: String, step: Int, label: LocalizedStringKey) -> some View {
        Button {
            let list = stage.dayPaintings
            guard let current = list.firstIndex(where: { $0.id == stage.selectedPaintingID }) else { return }
            let target = min(max(current + step, 0), list.count - 1)
            stage.selectPainting(list[target].id)
        } label: {
            Image(decorative: image).resizable().scaledToFit().frame(width: 56 * scale, height: 56 * scale)
                .scaleEffect(x: step > 0 ? -1 : 1)
                .frame(width: 80 * scale, height: 80 * scale, alignment: step < 0 ? .leading : .trailing)
                .padding(step < 0 ? .leading : .trailing, -3 * scale)
                .contentShape(Rectangle())
        }
        .buttonStyle(.tapSound)
        .accessibilityLabel(label)
    }
}

private struct Thumbnail: View {
    @Environment(\.reportScale) private var scale
    let painting: Painting
    let stage: ReportStage
    let chosen: Bool
    @State private var image: CGImage?

    var body: some View {
        let width = 379 * scale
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
        .overlay(picture.stroke(ReportPalette.border, lineWidth: 1))
        .shadow(color: .black.opacity(0.25), radius: 4 * scale, x: 4 * scale, y: 4 * scale)
        .padding(10 * scale)
        .background(chosen ? ReportPalette.chosen : .clear, in: shape)
        .overlay(shape.stroke(chosen ? ReportPalette.green : .clear, lineWidth: 2))
        .contentShape(Rectangle())
        .task(id: painting.id) { image = await stage.thumbnail(for: painting.id) }
    }
}
