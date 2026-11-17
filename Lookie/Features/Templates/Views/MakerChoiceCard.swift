//
//  MakerChoiceCard.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 17/11/26.
//

import SwiftUI

// One of the two big cards of "Buat Sendiri": a brown icon, a title, two lines of words and a glass button; `decorate` lets the page hang something on that button, such as a pop-up that opens beside it. Sizes are Figma points of the 1338-point wide frame, and `scale` turns them into screen points.
struct MakerChoiceCard<Icon: View, Footer: View>: View {
    let title: LocalizedStringKey
    let detail: LocalizedStringKey
    let button: LocalizedStringKey
    let scale: CGFloat
    let action: () -> Void
    let icon: Icon
    let decorate: (GlassButton) -> Footer

    init(title: LocalizedStringKey, detail: LocalizedStringKey, button: LocalizedStringKey, scale: CGFloat, action: @escaping () -> Void,
         @ViewBuilder icon: () -> Icon, @ViewBuilder decorate: @escaping (GlassButton) -> Footer) {
        self.title = title
        self.detail = detail
        self.button = button
        self.scale = scale
        self.action = action
        self.icon = icon()
        self.decorate = decorate
    }

    @ScaledMetric(relativeTo: .largeTitle) private var growth: CGFloat = 1

    static var width: CGFloat { 403 }
    static var height: CGFloat { 550.692 }

    private static var radius: CGFloat { 36 }
    private static var iconTile: Color { Color(red: 0.635, green: 0.443, blue: 0.306) }
    private static var titleInk: Color { Color(red: 0.22, green: 0.184, blue: 0.157) }
    private static var detailInk: Color { Color(red: 0.49, green: 0.424, blue: 0.365) }

    var body: some View {
        VStack(spacing: 20 * scale) {
            iconTile
            Text(title)
                .font(Theme.signFont(size: 36 * scale))
                .foregroundStyle(Self.titleInk)
                .boldened(Self.titleInk, by: 1.2 * scale)
                .accessibilityAddTraits(.isHeader)
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .minimumScaleFactor(0.6)
                .frame(minHeight: 48 * scale)
            Text(detail)
                .font(Theme.signFont(size: 21 * scale))
                .foregroundStyle(Self.detailInk)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .frame(minHeight: 56 * scale)
                .padding(.horizontal, 20 * scale)
            decorate(GlassButton(title: button, width: 240 * scale, height: 60 * scale, action: action))
        }
        .padding(.vertical, 20 * scale)
        .frame(width: cardWidth * scale)
        .frame(minHeight: Self.height * scale)
        .background(card)
    }

    // The card grows wider with Larger Text so the bigger glass button and words fit inside it.
    private var cardWidth: CGFloat { max(Self.width, 240 * Theme.grown(growth) + 90) }

    private var iconTile: some View {
        icon
            .accessibilityHidden(true)
            .frame(width: 70 * scale, height: 70 * scale)
            .frame(width: 120 * scale, height: 120 * scale)
            .background(Self.iconTile, in: RoundedRectangle(cornerRadius: 31 * scale, style: .continuous))
    }

    private var card: some View {
        let shape = RoundedRectangle(cornerRadius: Self.radius * scale, style: .continuous)
        return shape
            .fill(.white.opacity(0.38))
            .overlay(shape.strokeBorder(.white.opacity(0.78), lineWidth: 1))
            .shadow(color: Color(red: 0.22, green: 0.18, blue: 0.14).opacity(0.1), radius: 14 * scale / 2, y: 12 * scale)
    }
}

extension MakerChoiceCard where Footer == GlassButton {
    init(title: LocalizedStringKey, detail: LocalizedStringKey, button: LocalizedStringKey, scale: CGFloat, action: @escaping () -> Void,
         @ViewBuilder icon: () -> Icon) {
        self.init(title: title, detail: detail, button: button, scale: scale, action: action, icon: icon, decorate: { $0 })
    }
}

#Preview(traits: .landscapeLeft) {
    HStack(spacing: 140) {
        MakerChoiceCard(title: "Dari gambar", detail: "Ambil foto atau pilih gambar\ndari galeri perangkatmu.", button: "Pilih gambar", scale: 1, action: {}) {
            Image(decorative: "iconCamera").resizable()
        }
        MakerChoiceCard(title: "Dari tulisan", detail: "Tulis apa yang\nmau kamu gambar.", button: "Mulai menulis", scale: 1, action: {}) {
            Image(systemName: "text.bubble").resizable().scaledToFit().foregroundStyle(.white)
        }
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background(.gray)
}
