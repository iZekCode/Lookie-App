//
//  CanvasSettingsBoard.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 09/11/26.
//

import SwiftUI

// The settings board over the canvas (a tap on the dark area around the board carries on painting): music volume, sound effects volume, voice command volume (only on a template, since a free canvas has no spoken guide), brush size and how far the hand reaches, then two wooden signs: start over (left) and carry on (right). Leaving, undo and the camera picture sit on the canvas itself. Sizes follow the Figma frame, 1561 points wide.
struct CanvasSettingsBoard: View {
    @Binding var settings: CanvasSettings
    let scale: CGFloat
    var hasVoice = true
    let restart: () -> Void
    let resume: () -> Void

    private static let rowTop: CGFloat = 290
    private static let rowStep: CGFloat = 138
    private static let rowHeight: CGFloat = 120
    private static let signWidth: CGFloat = 340

    var body: some View {
        ZStack(alignment: .topLeading) {
            Color.black.opacity(0.6)
                .contentShape(Rectangle())
                .onTapGesture(perform: resume)
                .accessibilityHidden(true)
            Image(decorative: "boardWood")
                .resizable()
                .frame(width: 1056.8 * scale, height: (699.4 + taller) * scale)
                .contentShape(Rectangle())
                .onTapGesture {}
                .shadow(color: .black.opacity(0.35), radius: 14.9 * scale, x: 10 * scale, y: 10 * scale)
                .offset(x: 253 * scale, y: (214 + lift) * scale)
            SignButton(title: "Pengaturan", width: 300 * scale, bold: true) {}
                .allowsHitTesting(false)
                .accessibilityRemoveTraits(.isButton)
                .accessibilityAddTraits(.isHeader)
                .signShadow(scale)
                .offset(x: 631 * scale, y: (140 + lift) * scale)

            row(0, symbol: .system("music.note"), title: "Musik") {
                WoodSlider(value: $settings.musicVolume, range: CanvasSettings.volumeRange, scale: scale, label: "Musik")
            }
            row(1, symbol: .asset("iconVolume"), title: "Efek Suara") {
                WoodSlider(value: $settings.effectsVolume, range: CanvasSettings.volumeRange, scale: scale, label: "Efek Suara")
            }
            if hasVoice {
                row(2, symbol: .system("person.wave.2.fill"), title: "Perintah Suara") {
                    WoodSlider(value: $settings.voiceVolume, range: CanvasSettings.volumeRange, scale: scale, label: "Perintah Suara")
                }
            }
            row(hasVoice ? 3 : 2, symbol: .system("paintbrush.pointed"), title: "Ukuran Kuas") {
                WoodSlider(value: $settings.characterSize, range: CanvasLayout.brushSizeRange, scale: scale, label: "Ukuran Kuas")
            }
            row(hasVoice ? 4 : 3, symbol: .asset("iconMouse"), title: "Sensitivitas") {
                WoodSlider(value: $settings.sensitivity, range: CanvasSettings.sensitivityRange, scale: scale, label: "Sensitivitas")
            }

            GlassButton(title: "Mulai Ulang", width: Self.signWidth * scale, action: restart)
                .signShadow(scale)
                .offset(x: 426 * scale, y: (832 + taller + lift) * scale)
            GlassButton(title: "Lanjutkan", width: Self.signWidth * scale, action: resume)
                .signShadow(scale)
                .offset(x: 796 * scale, y: (832 + taller + lift) * scale)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(.isModal)
        .accessibilityAction(.escape, resume)
        .onAppear { AccessibilityNotification.ScreenChanged(nil).post() }
    }

    // The Figma frame holds four strips; with the voice strip the board has five, so it is taller and moves up by half a strip to stay in the middle.
    private var taller: CGFloat { hasVoice ? Self.rowStep : 0 }
    private var lift: CGFloat { -taller / 2 }

    private enum Symbol {
        case asset(String)
        case system(String)
    }

    // One dark strip of the board, with whatever goes on it.
    private func strip<Content: View>(_ index: Int, @ViewBuilder content: () -> Content) -> some View {
        let x: CGFloat = 352
        let width: CGFloat = 898
        let top = Self.rowTop + lift + CGFloat(index) * Self.rowStep
        return ZStack(alignment: .topLeading) {
            Image(decorative: "boardRow").resizable().frame(width: width * scale, height: Self.rowHeight * scale)
            content().frame(width: width * scale, height: Self.rowHeight * scale)
        }
        .frame(width: width * scale, height: Self.rowHeight * scale, alignment: .topLeading)
        .offset(x: x * scale, y: top * scale)
    }

    // A strip with one setting: an icon on a wooden tile, the name, and the control on the right.
    private func row<Control: View>(_ index: Int, symbol: Symbol, title: LocalizedStringKey, @ViewBuilder control: () -> Control) -> some View {
        strip(index) {
            HStack(spacing: 0) {
                tile(symbol)
                    .padding(.leading, 28 * scale)
                label(title)
                Spacer(minLength: 0)
                control()
                    .frame(width: 540 * scale)
                    .padding(.trailing, 24 * scale)
            }
        }
    }

    // Every setting name is written at the same size.
    private func label(_ title: LocalizedStringKey, width: CGFloat = 175) -> some View {
        Text(title)
            .font(Theme.signFont(size: Theme.FontSize.body * scale))
            .foregroundStyle(.white)
            .lineLimit(1)
            .fixedSize()
            .frame(width: width * scale, alignment: .leading)
            .padding(.leading, 20 * scale)
    }

    private func tile(_ symbol: Symbol) -> some View {
        Group {
            switch symbol {
            case .asset(let name):
                Image(decorative: name).resizable().frame(width: 58 * scale, height: 58 * scale)
            case .system(let name):
                Image(systemName: name)
                    .scaledFont(size: 44 * scale, weight: .regular)
                    .foregroundStyle(.white)
                    .frame(width: 58 * scale, height: 58 * scale)
            }
        }
        .padding(16 * scale)
        .background(Color(red: 0.55, green: 0.39, blue: 0.28), in: RoundedRectangle(cornerRadius: 10 * scale))
        .shadow(color: .black.opacity(0.25), radius: 1, x: 2, y: 2)
        .accessibilityHidden(true)
    }
}

private extension View {
    // The soft shadow under the wooden signs of the board.
    func signShadow(_ scale: CGFloat) -> some View {
        shadow(color: .black.opacity(0.3), radius: 3 * scale, x: 5 * scale, y: 5 * scale)
    }
}

#Preview(traits: .landscapeLeft) {
    @Previewable @State var settings = CanvasSettings()
    GeometryReader { proxy in
        ZStack {
            Color.gray
            CanvasSettingsBoard(settings: $settings, scale: proxy.size.width / 1561, restart: {}, resume: {})
        }
    }
}
