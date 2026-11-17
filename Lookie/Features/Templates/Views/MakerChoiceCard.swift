//
//  MakerChoiceCard.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 17/11/26.
//

import SwiftUI

// One of the two big cards of "Buat Sendiri": a light grey icon tile, a title and two lines of words; the whole card is the button. Sizes are Figma points of the 1338-point wide frame, and `scale` turns them into screen points.
struct MakerChoiceCard<Icon: View>: View {
    let title: LocalizedStringKey
    let detail: LocalizedStringKey
    let scale: CGFloat
    let action: () -> Void
    let icon: Icon

    init(title: LocalizedStringKey, detail: LocalizedStringKey, scale: CGFloat, action: @escaping () -> Void,
         @ViewBuilder icon: () -> Icon) {
        self.title = title
        self.detail = detail
        self.scale = scale
        self.action = action
        self.icon = icon()
    }

    @ScaledMetric(relativeTo: .largeTitle) private var growth: CGFloat = 1

    static var width: CGFloat { 403 }
    static var height: CGFloat { 550.692 }

    private static var radius: CGFloat { 36 }
    private static var iconTile: Color { Color(red: 0.894, green: 0.886, blue: 0.875) }
    private static var titleInk: Color { .black }
    private static var detailInk: Color { Color(white: 0.3) }

    var body: some View {
        Button(action: action) {
            VStack(spacing: 20 * scale) {
                iconTile
                Text(title)
                    .font(Theme.signFont(size: 42 * scale))
                    .foregroundStyle(Self.titleInk)
                    .boldened(Self.titleInk, by: 1.2 * scale)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .minimumScaleFactor(0.6)
                    .frame(minHeight: 48 * scale)
                Text(detail)
                    .font(Theme.signFont(size: 28 * scale))
                    .foregroundStyle(Self.detailInk)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(minHeight: 56 * scale)
                    .padding(.horizontal, 20 * scale)
            }
            .padding(.vertical, 20 * scale)
            .frame(width: cardWidth * scale)
            .frame(minHeight: Self.height * scale)
            .background(card)
            .contentShape(RoundedRectangle(cornerRadius: Self.radius * scale, style: .continuous))
        }
        .buttonStyle(.tapSound)
    }

    // The card grows wider with Larger Text so the bigger words fit inside it.
    private var cardWidth: CGFloat { max(Self.width, 240 * Theme.grown(growth) + 90) }

    private var iconTile: some View {
        icon
            .accessibilityHidden(true)
            .frame(width: 80 * scale, height: 80 * scale)
            .frame(width: 140 * scale, height: 140 * scale)
            .background(Self.iconTile, in: RoundedRectangle(cornerRadius: 36 * scale, style: .continuous))
    }

    private var card: some View {
        let shape = RoundedRectangle(cornerRadius: Self.radius * scale, style: .continuous)
        return shape
            .fill(.white.opacity(0.38))
            .overlay(shape.strokeBorder(.white.opacity(0.78), lineWidth: 1))
            .shadow(color: Color(red: 0.22, green: 0.18, blue: 0.14).opacity(0.1), radius: 14 * scale / 2, y: 12 * scale)
    }
}

#Preview(traits: .landscapeLeft) {
    HStack(spacing: 140) {
        MakerChoiceCard(title: "Dari gambar", detail: "Ambil foto atau pilih gambar\ndari galeri perangkatmu.", scale: 1, action: {}) {
            Image(decorative: "iconCamera").resizable()
        }
        MakerChoiceCard(title: "Dari tulisan", detail: "Tulis apa yang\nmau kamu gambar.", scale: 1, action: {}) {
            Image(systemName: "text.bubble").resizable().scaledToFit().foregroundStyle(.black)
        }
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background(.gray)
}
