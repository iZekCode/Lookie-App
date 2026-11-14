//
//  ConsentView.swift
//  Rona
//
//  Created by Filbert Naldo Wijaya on 05/11/26.
//

import SwiftUI

// The first screen, for the parent: a wooden board of five short notes; nothing is logged in or uploaded until they agree. Sizes follow the Figma frame, 1561 points wide.
struct ConsentView: View {
    let consent: ConsentStore

    static let privacyPolicyURL = URL(string: "https://rona.example/privacy")!

    @Environment(\.openURL) private var openURL

    private static let frame = CGSize(width: 1561, height: 1090)
    private static let stripTop: CGFloat = 262
    private static let stripHeight: CGFloat = 92
    private static let stripGap: CGFloat = 14

    private static let notes: [(symbol: String, text: LocalizedStringKey)] = [
        ("camera", "Kamera depan digunakan untuk mengenali gerakan tangan dan lengan anak selama bermain. Video tidak akan dikirim atau dibagikan ke mana pun."),
        ("icloud.and.arrow.up", "Yang diunggah: gambar lukisan, angka gerakan (jangkauan, genggaman, peta gerak), dan gambar garis buatan anak. Tanpa nama atau email."),
        ("photo.on.rectangle.angled", "Di “Buat Sendiri”, foto atau kata yang dipilih dikirim ke Google Gemini untuk dijadikan gambar garis. Fotonya tidak kami simpan."),
        ("ruler", "Data gerakan yang ditampilkan merupakan perkiraan berdasarkan kamera 2D, bukan hasil pemeriksaan atau pengukuran medis."),
        ("trash", "Akun dan seluruh data di dalamnya dapat dihapus kapan saja."),
    ]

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
            Image("boardWood")
                .resizable()
                .frame(width: 1056.8 * scale, height: 699.4 * scale)
                .shadow(color: .black.opacity(0.35), radius: 14.9 * scale, x: 10 * scale, y: 10 * scale)
                .offset(x: 252 * scale, y: 195 * scale)

            ForEach(Self.notes.indices, id: \.self) { index in
                strip(index, scale: scale)
            }

            Button { openURL(Self.privacyPolicyURL) } label: {
                TitleSign(title: "Kebijakan Privasi", scale: scale)
            }
            .buttonStyle(.tapSound)
            .offset(x: 530.5 * scale)

            SignButton(title: "Mengerti dan Setuju", width: 520 * scale, bold: true) {
                consent.accept()
            }
            .shadow(color: .black.opacity(0.3), radius: 3 * scale, x: 5 * scale, y: 5 * scale)
            .offset(x: 520.5 * scale, y: 800 * scale)
        }
        .frame(width: Self.frame.width * scale, height: Self.frame.height * scale, alignment: .topLeading)
    }

    private func strip(_ index: Int, scale: CGFloat) -> some View {
        let note = Self.notes[index]
        let top = Self.stripTop + CGFloat(index) * (Self.stripHeight + Self.stripGap)
        return ZStack(alignment: .leading) {
            Image("boardRow").resizable().frame(width: 888 * scale, height: Self.stripHeight * scale)
            HStack(spacing: 36 * scale) {
                Image(systemName: note.symbol)
                    .scaledFont(size: 38 * scale, weight: .regular)
                    .foregroundStyle(.white)
                    .frame(width: 50 * scale)
                    .accessibilityHidden(true)
                Text(note.text)
                    .font(Theme.signFont(size: Theme.FontSize.label * scale))
                    .foregroundStyle(.white)
                    .lineSpacing(10 * scale)
                    .minimumScaleFactor(0.4)
                    .frame(width: 720 * scale, height: (Self.stripHeight - 20) * scale, alignment: .leading)
            }
            .padding(.leading, 38 * scale)
        }
        .frame(width: 888 * scale, height: Self.stripHeight * scale, alignment: .leading)
        .offset(x: 337 * scale, y: top * scale)
    }
}

#Preview(traits: .landscapeLeft) {
    ConsentView(consent: ConsentStore(defaults: UserDefaults(suiteName: "preview")!))
}
