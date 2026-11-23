//
//  PaintingCarousel.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 23/11/26.
//

import SwiftUI

// The chosen painting of the day shown big, with an arrow on each side and dots under it to move to the other paintings; tapping it opens it full size.
struct PaintingCarousel: View {
    @Environment(\.reportScale) private var scale
    let stage: ReportStage
    let router: AppRouter
    @State private var image: CGImage?

    private var paintings: [Painting] { stage.dayPaintings }
    private var index: Int { paintings.firstIndex { $0.id == stage.selectedPaintingID } ?? 0 }

    var body: some View {
        VStack(spacing: 20 * scale) {
            HStack(spacing: 120 * scale) {
                arrow("chevron.backward", label: "Lukisan sebelumnya", step: -1)
                picture
                arrow("chevron.forward", label: "Lukisan berikutnya", step: 1)
            }
            .frame(maxWidth: .infinity)
            if paintings.count > 1 { dots }
        }
    }

    private var picture: some View {
        let shape = RoundedRectangle(cornerRadius: 20 * scale, style: .continuous)
        return Button { open() } label: {
            ZStack {
                Color.white
                if let image {
                    Image(decorative: image, scale: 1).resizable().scaledToFill()
                }
            }
            .aspectRatio(1112 / 775.56, contentMode: .fit)
            .clipShape(shape)
            .overlay(shape.stroke(ReportColors.line, lineWidth: 1.5))
            .contentShape(shape)
        }
        .buttonStyle(.tapSound)
        .frame(maxWidth: 960 * scale)
        .accessibilityLabel(Text("Lukisan nomor \(index + 1)"))
        .accessibilityHint("Ketuk dua kali untuk membuka lukisan")
        .task(id: stage.selectedPaintingID) {
            guard let id = stage.selectedPaintingID else { return }
            image = nil
            image = await stage.pageImage(for: id)
        }
    }

    private func arrow(_ symbol: String, label: LocalizedStringKey, step: Int) -> some View {
        let target = index + step
        let available = paintings.indices.contains(target)
        return GlassIconButton(symbol: symbol, label: label, size: 64) {
            stage.selectPainting(paintings[target].id)
        }
        .opacity(available ? 1 : 0.35)
        .disabled(!available)
    }

    private var dots: some View {
        HStack(spacing: 8 * scale) {
            ForEach(Array(paintings.enumerated()), id: \.element.id) { position, painting in
                Circle()
                    .fill(position == index ? ReportColors.ink : ReportColors.ink.opacity(0.25))
                    .frame(width: 10 * scale, height: 10 * scale)
                    .onTapGesture { stage.selectPainting(painting.id) }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Lukisan \(index + 1) dari \(paintings.count)"))
    }

    private func open() {
        guard let id = stage.selectedPaintingID else { return }
        router.go(Flow.open(id, from: .report))
    }
}
