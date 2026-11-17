//
//  ConsentView.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 05/11/26.
//

import SwiftUI

// The first screen: the app's name on a wooden board and one "Mulai" sign; pressing it means the parent agrees to the privacy policy and terms on the website. Sizes follow the Figma frame, 1561 points wide.
struct ConsentView: View {
    let consent: ConsentStore

    @Environment(\.openURL) private var openURL

    private static let frame = CGSize(width: 1561, height: 1090)

    var body: some View {
        GeometryReader { proxy in
            let scale = proxy.size.width / Self.frame.width
            ZStack(alignment: .topLeading) {
                WallBackdrop(size: proxy.size, dim: 0.5)
                    .blur(radius: 5.4)
                content(scale: scale)
                    .offset(y: (proxy.size.height - Self.frame.height * scale) / 2)
            }
        }
        .ignoresSafeArea()
    }

    private func content(scale: CGFloat) -> some View {
        ZStack(alignment: .topLeading) {
            Image(decorative: "boardWood")
                .resizable()
                .frame(width: 1056.8 * scale, height: 699.4 * scale)
                .shadow(color: .black.opacity(0.35), radius: 14.9 * scale, x: 10 * scale, y: 10 * scale)
                .offset(x: 252 * scale, y: 195 * scale)

            VStack(spacing: 6 * scale) {
                Text("Lookie")
                    .font(Theme.signFont(size: 170 * scale))
                    .foregroundStyle(.white)
                    .boldened(.white, by: 2.4 * scale)
                Text("Melukis di udara")
                    .font(Theme.signFont(size: Theme.FontSize.title * scale))
                    .foregroundStyle(.white.opacity(0.9))
            }
            .frame(width: 1056.8 * scale)
            .offset(x: 252 * scale, y: 290 * scale)
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)

            SignButton(title: "Mulai", width: 520 * scale, bold: true) {
                consent.accept()
            }
            .accessibilityHint("Berarti kamu setuju dengan kebijakan privasi dan syarat penggunaan")
            .shadow(color: .black.opacity(0.3), radius: 3 * scale, x: 5 * scale, y: 5 * scale)
            .offset(x: 520.5 * scale, y: 620 * scale)

            Text("Dengan menekan Mulai, kamu setuju dengan [Kebijakan Privasi](lookie-link://privacy) dan [Syarat Penggunaan](lookie-link://terms).")
                .font(Theme.signFont(size: Theme.FontSize.label * scale))
                .foregroundStyle(.white)
                .tint(Theme.sunlight)
                .multilineTextAlignment(.center)
                .frame(width: 900 * scale)
                .offset(x: 330.5 * scale, y: 930 * scale)
                .environment(\.openURL, OpenURLAction { link in
                    guard let destination = LegalLinks.destination(of: link) else { return .systemAction }
                    openURL(destination)
                    return .handled
                })
        }
        .frame(width: Self.frame.width * scale, height: Self.frame.height * scale, alignment: .topLeading)
    }
}

#Preview(traits: .landscapeLeft) {
    ConsentView(consent: ConsentStore(defaults: UserDefaults(suiteName: "preview")!))
}
