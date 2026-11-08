//
//  CanvasSettingsPanel.swift
//  Rona
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import SwiftUI

// The settings menu behind the gear: character size, sound, restart canvas, save image, guide and quit.
struct CanvasSettingsPanel: View {
    @Binding var settings: CanvasSettings
    let hasDrawing: Bool
    let hasGuide: Bool
    let saveImage: () -> Void
    let restart: () -> Void
    let quit: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Pengaturan")
                .font(.system(size: 26, weight: .black, design: .rounded))

            group("Karakter") {
                HStack {
                    Label("Ukuran karakter", systemImage: "slider.horizontal.3")
                        .font(.system(size: 18, weight: .bold, design: .rounded))
                    Spacer()
                    Text(String(format: "%.1f×", settings.characterSize))
                        .font(.system(size: 16, weight: .semibold, design: .rounded))
                        .foregroundStyle(.secondary)
                }
                HStack(spacing: 8) {
                    Image(systemName: "circle.fill").font(.system(size: 8)).foregroundStyle(.secondary)
                    Slider(value: $settings.characterSize, in: CanvasLayout.brushSizeRange)
                    Image(systemName: "circle.fill").font(.system(size: 20)).foregroundStyle(.secondary)
                }
            }

            group("Suara") {
                Toggle(isOn: $settings.soundOn) {
                    Label("Musik & efek suara", systemImage: settings.soundOn ? "speaker.wave.2.fill" : "speaker.slash.fill")
                        .font(.system(size: 18, weight: .bold, design: .rounded))
                }
            }

            group("Kanvas") {
                row("Simpan gambar", symbol: "photo.artframe", tint: .pink, enabled: hasDrawing, action: saveImage)
                row("Ulangi kanvas", symbol: "arrow.counterclockwise", tint: .orange, enabled: hasDrawing, action: restart)
            }

            group("Bantuan") {
                Toggle(isOn: $settings.showOutline) {
                    Label("Panduan gambar", systemImage: "questionmark.circle.fill")
                        .font(.system(size: 18, weight: .bold, design: .rounded))
                }
                .disabled(!hasGuide)
            }

            row("Keluar ke beranda", symbol: "house.fill", tint: .red, enabled: true, action: quit)
        }
        .foregroundStyle(Theme.ink)
        .padding(22)
        .frame(width: 360)
        .presentationCompactAdaptation(.popover)
    }

    private func group<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title.uppercased())
                .font(.system(size: 13, weight: .heavy, design: .rounded))
                .foregroundStyle(.secondary)
            VStack(alignment: .leading, spacing: 14) { content() }
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.primary.opacity(0.05), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
    }

    private func row(_ title: String, symbol: String, tint: Color, enabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: symbol)
                    .font(.system(size: 17, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 40, height: 40)
                    .background(tint.gradient, in: Circle())
                Text(title).font(.system(size: 18, weight: .bold, design: .rounded))
                Spacer(minLength: 0)
            }
            .frame(minHeight: 48)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
        .opacity(enabled ? 1 : 0.4)
    }
}
