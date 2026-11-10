//
//  CanvasSettingsBoard.swift
//  Rona
//
//  Created by Filbert Naldo Wijaya on 09/11/26.
//

import SwiftUI

// The settings board over the canvas (a tap on the dark area around the board carries on painting): volume, brush size, how far the hand reaches, and the switches for the drawing guide (only on a template) and the camera picture, then three wooden signs to carry on, leave or start over. Sizes follow the Figma frame, 1561 points wide.
struct CanvasSettingsBoard: View {
    @Binding var settings: CanvasSettings
    let scale: CGFloat
    let hasGuide: Bool
    let resume: () -> Void
    let restart: () -> Void
    let quit: () -> Void

    private static let rowTop: CGFloat = 290
    private static let rowStep: CGFloat = 138
    private static let rowHeight: CGFloat = 120

    var body: some View {
        ZStack(alignment: .topLeading) {
            Color.black.opacity(0.6)
                .contentShape(Rectangle())
                .onTapGesture(perform: resume)
            Image("boardWood")
                .resizable()
                .frame(width: 1056.8 * scale, height: 699.4 * scale)
                .contentShape(Rectangle())
                .onTapGesture {}
                .shadow(color: .black.opacity(0.35), radius: 14.9 * scale, x: 10 * scale, y: 10 * scale)
                .offset(x: 253 * scale, y: 214 * scale)
            SignButton(title: "Pengaturan", width: 300 * scale, bold: true) {}
                .allowsHitTesting(false)
                .signShadow(scale)
                .offset(x: 631 * scale, y: 140 * scale)

            row(0, symbol: .asset("iconVolume"), title: "Volume") {
                WoodSlider(value: $settings.volume, range: CanvasSettings.volumeRange, scale: scale, label: "Volume")
            }
            row(1, symbol: .system("paintbrush.pointed"), title: "Ukuran Kuas") {
                WoodSlider(value: $settings.characterSize, range: CanvasLayout.brushSizeRange, scale: scale, label: "Ukuran Kuas")
            }
            row(2, symbol: .asset("iconMouse"), title: "Sensitivitas") {
                WoodSlider(value: $settings.sensitivity, range: CanvasSettings.sensitivityRange, scale: scale, label: "Sensitivitas")
            }
            if hasGuide {
                strip(3, x: 352, width: 380) {
                    toggle(symbol: .system("pencil.and.outline"), title: "Panduan", isOn: $settings.showOutline, labelWidth: 135)
                }
                strip(3, x: 746, width: 504) {
                    cameraOptions
                }
            } else {
                strip(3) {
                    cameraOptions
                }
            }

            SignButton(title: "Lanjutkan", width: 266.8 * scale, action: resume)
                .signShadow(scale)
                .offset(x: 647.6 * scale, y: 832 * scale)
            SignButton(title: "Keluar", width: 210.9 * scale, action: quit)
                .signShadow(scale)
                .offset(x: 416 * scale, y: 874 * scale)
            SignButton(title: "Ulangi", width: 210.9 * scale, action: restart)
                .signShadow(scale)
                .offset(x: 936 * scale, y: 874 * scale)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private enum Symbol {
        case asset(String)
        case system(String)
    }

    // One dark strip of the board, with whatever goes on it; a row can be split into two narrower strips side by side.
    private func strip<Content: View>(_ index: Int, x: CGFloat = 352, width: CGFloat = 898, @ViewBuilder content: () -> Content) -> some View {
        let top = Self.rowTop + CGFloat(index) * Self.rowStep
        return ZStack(alignment: .topLeading) {
            Image("boardRow").resizable().frame(width: width * scale, height: Self.rowHeight * scale)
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

    // The camera picture as three numbered choices: 1 off, 2 small in the corner, 3 full screen over the fabric.
    private var cameraOptions: some View {
        HStack(spacing: 0) {
            tile(.system("camera"))
                .padding(.leading, 28 * scale)
            label("Kamera", width: 115)
            Spacer(minLength: 0)
            HStack(spacing: 10 * scale) {
                ForEach(CameraMode.allCases, id: \.self) { mode in
                    cameraOption(mode)
                }
            }
            .padding(.trailing, 28 * scale)
        }
    }

    private func cameraOption(_ mode: CameraMode) -> some View {
        let chosen = settings.cameraMode == mode
        return Button { settings.cameraMode = mode } label: {
            Text(verbatim: "\(mode.rawValue)")
                .font(Theme.signFont(size: Theme.FontSize.body * scale))
                .foregroundStyle(.white)
                .frame(width: 64 * scale, height: 64 * scale)
                .background(chosen ? Color(red: 1, green: 0.42, blue: 0) : Color(red: 0.55, green: 0.39, blue: 0.28),
                            in: RoundedRectangle(cornerRadius: 10 * scale))
                .shadow(color: .black.opacity(0.25), radius: 1, x: 2, y: 2)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Self.cameraTitle(mode))
        .accessibilityAddTraits(chosen ? .isSelected : [])
    }

    private static func cameraTitle(_ mode: CameraMode) -> LocalizedStringKey {
        switch mode {
        case .off: "Tanpa Kamera"
        case .corner: "Kamera Kecil"
        case .full: "Kamera Penuh"
        }
    }

    // A switch with its icon and name; a compact one drops the name (it stays for VoiceOver) so it fits a narrow strip.
    private func toggle(symbol: Symbol, title: LocalizedStringKey, isOn: Binding<Bool>, compact: Bool = false, labelWidth: CGFloat = 175) -> some View {
        HStack(spacing: 0) {
            tile(symbol)
                .padding(.leading, 28 * scale)
            if compact {
                Spacer(minLength: 0)
            } else {
                label(title, width: labelWidth)
            }
            Toggle(title, isOn: isOn)
                .labelsHidden()
                .tint(Color(red: 1, green: 0.42, blue: 0))
                .scaleEffect(1.5 * scale)
                .frame(width: 80 * scale)
                .padding(.trailing, compact ? 28 * scale : 0)
            if !compact { Spacer(minLength: 0) }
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
                Image(name).resizable().frame(width: 58 * scale, height: 58 * scale)
            case .system(let name):
                Image(systemName: name)
                    .font(.system(size: 44 * scale, weight: .regular))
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
            CanvasSettingsBoard(settings: $settings, scale: proxy.size.width / 1561, hasGuide: true,
                                resume: {}, restart: {}, quit: {})
        }
    }
}
