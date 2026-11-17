//
//  ConsentView.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 05/11/26.
//

import SwiftUI

// The first screen: the app's name and what it does on one liquid glass pane over the wall, and a "Mulai" button; pressing it means a parent or guardian agrees to the privacy policy and terms on the website. Sizes follow the Figma frame, 1561 points wide.
struct ConsentView: View {
    let consent: ConsentStore
    let clock: RoomClock
    let loader: GalleryRoomLoader

    @Environment(\.openURL) private var openURL
    @ScaledMetric(relativeTo: .largeTitle) private var growth: CGFloat = 1

    private static let ink = Color.black
    private static let mutedInk = Color(white: 0.3)
    private static let link = Color(red: 0.07, green: 0.15, blue: 0.35)

    var body: some View {
        WallBackground(clock: clock, loader: loader) { _ in
            GeometryReader { proxy in
                let scale = proxy.size.width / 1561
                pane(scale: scale)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
    }

    private func pane(scale: CGFloat) -> some View {
        let grown = Theme.grown(growth)
        return VStack(spacing: 0) {
            VStack(spacing: 14 * scale) {
                Text("Lookie")
                    .font(Theme.signFont(size: 150 * scale))
                    .foregroundStyle(Self.ink)
                    .boldened(Self.ink, by: 2.4 * scale)
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                    .accessibilityAddTraits(.isHeader)
                Text("Melukis di udara")
                    .font(Theme.signFont(size: Theme.FontSize.title * scale))
                    .foregroundStyle(Self.ink)
                    .multilineTextAlignment(.center)
                Text("Lukis dengan gerakan tangan di depan kamera iPad.")
                    .font(Theme.signFont(size: 30 * scale))
                    .foregroundStyle(Self.mutedInk)
                    .multilineTextAlignment(.center)
                    .padding(.top, 4 * scale)
            }
            .accessibilityElement(children: .combine)

            GlassButton(title: "Mulai", width: 420 * scale) { consent.accept() }
                .accessibilityHint("Berarti orang tua atau wali setuju dengan kebijakan privasi dan syarat penggunaan")
                .padding(.top, 56 * scale * grown)

            Text("Dengan menekan Mulai, orang tua atau wali menyetujui [Kebijakan Privasi](lookie-link://privacy) dan [Syarat Penggunaan](lookie-link://terms).")
                .font(Theme.signFont(size: 24 * scale))
                .foregroundStyle(Self.mutedInk)
                .tint(Self.link)
                .multilineTextAlignment(.center)
                .padding(.top, 36 * scale * grown)
                .environment(\.openURL, OpenURLAction { link in
                    guard let destination = LegalLinks.destination(of: link) else { return .systemAction }
                    openURL(destination)
                    return .handled
                })
        }
        .padding(.horizontal, 72 * scale * grown)
        .padding(.vertical, 64 * scale * grown)
        .frame(maxWidth: 1000 * scale * grown)
        .glassPanel(cornerRadius: 72 * scale)
        .padding(24 * scale)
    }
}

#Preview(traits: .landscapeLeft) {
    ConsentView(consent: ConsentStore(defaults: UserDefaults(suiteName: "preview")!),
                clock: RoomClock(), loader: AppServices.shared.galleryRoom)
}
