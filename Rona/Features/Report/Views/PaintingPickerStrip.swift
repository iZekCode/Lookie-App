//
//  PaintingPickerStrip.swift
//  Rona
//
//  Created by Filbert Naldo Wijaya on 10/11/26.
//

import SwiftUI

// The day's paintings in a row; the chosen one has a green frame, and tapping it again opens it full size.
struct PaintingPickerStrip: View {
    @Environment(\.reportScale) private var scale
    let stage: ReportStage
    let router: AppRouter

    var body: some View {
        let paintings = stage.dayPaintings
        HStack(spacing: 0) {
            arrow("reportPrev", step: -1, label: "Lukisan sebelumnya")
            ScrollViewReader { proxy in
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 40 * scale) {
                        ForEach(paintings) { painting in
                            Button { tap(painting) } label: {
                                Thumbnail(painting: painting, stage: stage, chosen: painting.id == stage.selectedPaintingID)
                            }
                            .buttonStyle(.tapSound)
                            .id(painting.id)
                        }
                    }
                    .padding(.vertical, 4 * scale)
                    .padding(.horizontal, 4 * scale)
                }
                .onChange(of: stage.selectedPaintingID) { _, id in
                    guard let id else { return }
                    withAnimation(.easeInOut(duration: 0.25)) { proxy.scrollTo(id, anchor: .center) }
                }
            }
            arrow("reportNext", step: 1, label: "Lukisan berikutnya")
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
            Image(image).resizable().scaledToFit().frame(width: 56 * scale, height: 56 * scale)
                .scaleEffect(x: step > 0 ? -1 : 1)
                .frame(width: 80 * scale, height: 80 * scale)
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
        let shape = RoundedRectangle(cornerRadius: 20 * scale, style: .continuous)
        ZStack {
            Color.white
            if let image {
                Image(decorative: image, scale: 1).resizable().scaledToFit()
            }
        }
        .aspectRatio(285 / 198, contentMode: .fit)
        .clipShape(RoundedRectangle(cornerRadius: 10 * scale, style: .continuous))
        .padding(16 * scale)
        .frame(width: 379 * scale)
        .background(chosen ? ReportPalette.chosen : .white, in: shape)
        .overlay(shape.stroke(chosen ? ReportPalette.green : ReportPalette.border, lineWidth: chosen ? 2 : 1))
        .task(id: painting.id) { image = await stage.thumbnail(for: painting.id) }
    }
}
