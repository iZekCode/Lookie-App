//
//  ConsentView.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 05/11/26.
//

import SwiftUI

// The first screen: the app's logo on one pale white card over the wall, the line about the privacy policy and terms, and an "Ayo Mulai" button under it; pressing it means a parent or guardian agrees to the privacy policy and terms on the website. Sizes follow the Figma frame, 1561 points wide.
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
        let shape = RoundedRectangle(cornerRadius: 72 * scale, style: .continuous)
        return VStack(spacing: 0) {
            LookieLogo(width: 560 * scale * grown)
                .accessibilityAddTraits(.isHeader)

            Text("Dengan menekan Ayo Mulai, orang tua atau wali menyetujui [Kebijakan Privasi](lookie-link://privacy) dan [Syarat Penggunaan](lookie-link://terms).")
                .font(Theme.signFont(size: 28 * scale))
                .foregroundStyle(Self.mutedInk)
                .tint(Self.link)
                .multilineTextAlignment(.center)
                .padding(.top, 56 * scale * grown)
                .environment(\.openURL, OpenURLAction { link in
                    guard let destination = LegalLinks.destination(of: link) else { return .systemAction }
                    openURL(destination)
                    return .handled
                })

            GlassButton(title: "Ayo Mulai", width: 280 * scale) { consent.accept() }
                .accessibilityHint("Berarti orang tua atau wali setuju dengan kebijakan privasi dan syarat penggunaan")
                .padding(.top, 28 * scale * grown)
        }
        .padding(.horizontal, 72 * scale * grown)
        .padding(.vertical, 64 * scale * grown)
        .frame(maxWidth: 1000 * scale * grown)
        .background(.white.opacity(0.35), in: shape)
        .overlay(shape.stroke(.white.opacity(0.5), lineWidth: 1))
        .padding(24 * scale)
    }
}

#Preview(traits: .landscapeLeft) {
    ConsentView(consent: ConsentStore(defaults: UserDefaults(suiteName: "preview")!),
                clock: RoomClock(), loader: AppServices.shared.galleryRoom)
}
