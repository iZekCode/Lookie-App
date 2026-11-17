//
//  CanvasSettingsBoard.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 09/11/26.
//

import SwiftUI

// The settings board over the canvas, a glass panel (a tap on the dim area around it carries on painting): voice command volume (only on a template, since a free canvas has no spoken guide), music, sound effects, how far the hand reaches and brush size, then two glass buttons: start over (left) and carry on (right). Leaving, undo and the camera picture sit on the canvas itself. Sizes follow the Figma frame, with `scale` the screen width over 1561 points.
struct CanvasSettingsBoard: View {
    @Binding var settings: CanvasSettings
    let scale: CGFloat
    var hasVoice = true
    let restart: () -> Void
    let resume: () -> Void

    @ScaledMetric(relativeTo: .largeTitle) private var growth: CGFloat = 1
    @Environment(\.dynamicTypeSize) private var typeSize

    private static let ink = Color(red: 0.17, green: 0.19, blue: 0.26)
    private static let navy = Color(red: 0.07, green: 0.15, blue: 0.35)
    private static let pixelsPerSize: Float = 12

    // `base` sizes the words, which Larger Text already grows; `unit` sizes the boxes, which may only grow a little so the board always fits the screen.
    private var base: CGFloat { scale * 0.8 }
    private var unit: CGFloat { base * min(Theme.grown(growth), 1.3) }
    private var isLarge: Bool { typeSize.isAccessibilitySize }

    var body: some View {
        ZStack {
            Color.black.opacity(0.25)
                .contentShape(Rectangle())
                .onTapGesture(perform: resume)
                .accessibilityHidden(true)
            VStack(spacing: -77 * unit) {
                panel
                buttons
            }
            .frame(width: 1384 * unit)
            .padding(.vertical, 16 * scale)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(.isModal)
        .accessibilityAction(.escape, resume)
        .onAppear { AccessibilityNotification.ScreenChanged(nil).post() }
    }

    // MARK: - Panel

    private var panel: some View {
        VStack(spacing: 16 * unit) {
            Text("Pengaturan")
                .font(Theme.signFont(size: (isLarge ? 64 : 100) * base))
                .foregroundStyle(Self.ink)
                .boldened(Self.ink, by: 1.2 * unit)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .padding(.top, 36 * unit)
                .padding(.bottom, 20 * unit)
                .accessibilityAddTraits(.isHeader)
            ViewThatFits(in: .vertical) {
                rows
                ScrollView { rows }.scrollIndicators(.hidden)
            }
        }
        .padding(.horizontal, 58 * unit)
        .padding(.bottom, 132 * unit)
        .frame(maxWidth: .infinity)
        .glassPanel(cornerRadius: 120 * unit)
    }

    private var rows: some View {
        VStack(spacing: 16 * unit) {
            if hasVoice {
                percentRow("Perintah Suara", symbol: "speaker.wave.2", value: $settings.voiceVolume, range: CanvasSettings.volumeRange)
            }
            percentRow("Musik", symbol: "music.note", value: $settings.musicVolume, range: CanvasSettings.volumeRange)
            percentRow("Efek Suara", symbol: "speaker.wave.2", value: $settings.effectsVolume, range: CanvasSettings.volumeRange)
            percentRow("Sensitivitas", symbol: "dot.scope", value: $settings.sensitivity, range: CanvasSettings.sensitivityRange)
            row("Ukuran Kuas", symbol: "paintbrush.pointed", value: $settings.characterSize, range: CanvasLayout.brushSizeRange) { brushPill }
        }
    }

    // One strip with a setting: an icon tile, the name, a slider and what it reads.
    private func row<Reading: View>(_ title: LocalizedStringKey, symbol: String, value: Binding<Float>, range: ClosedRange<Float>, @ViewBuilder reading: () -> Reading) -> some View {
        Group {
            if isLarge {
                VStack(alignment: .leading, spacing: 8 * unit) {
                    HStack(spacing: 20 * unit) {
                        tile(symbol)
                        Text(title)
                            .scaledFont(size: 40 * base, weight: .medium)
                            .foregroundStyle(Self.ink)
                            .lineLimit(2)
                            .minimumScaleFactor(0.7)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        reading()
                    }
                    GlassSlider(value: value, range: range, scale: unit, label: title)
                }
                .padding(.horizontal, 30 * unit)
                .padding(.vertical, 18 * unit)
            } else {
                HStack(spacing: 0) {
                    tile(symbol)
                        .padding(.leading, 30 * unit)
                    Text(title)
                        .scaledFont(size: 40 * base, weight: .medium)
                        .foregroundStyle(Self.ink)
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                        .frame(width: 420 * unit, alignment: .leading)
                        .padding(.leading, 26 * unit)
                    GlassSlider(value: value, range: range, scale: unit, label: title)
                        .frame(width: 454 * unit)
                    reading()
                        .padding(.leading, 24 * unit)
                        .frame(width: 215 * unit, alignment: .leading)
                }
                .frame(height: 128 * unit)
            }
        }
        .background(.white.opacity(0.35), in: RoundedRectangle(cornerRadius: 48 * unit, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 48 * unit, style: .continuous).stroke(.white.opacity(0.5), lineWidth: 1))
    }

    private func percentRow(_ title: LocalizedStringKey, symbol: String, value: Binding<Float>, range: ClosedRange<Float>) -> some View {
        let fraction = (value.wrappedValue - range.lowerBound) / (range.upperBound - range.lowerBound)
        return row(title, symbol: symbol, value: value, range: range) {
            Text("\(Int((fraction * 100).rounded()))%")
                .scaledFont(size: 38 * base, weight: .medium)
                .foregroundStyle(Self.ink)
                .monospacedDigit()
                .accessibilityHidden(true)
        }
    }

    private var brushPill: some View {
        let pixels = Int((settings.characterSize * Self.pixelsPerSize).rounded())
        return HStack(spacing: 10 * unit) {
            Circle().fill(Self.ink.opacity(0.85)).frame(width: 22 * unit, height: 22 * unit)
            Text("\(pixels) px")
                .scaledFont(size: 38 * base, weight: .medium)
                .foregroundStyle(Self.ink)
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.6)
        }
        .padding(.horizontal, 22 * unit)
        .frame(height: 70 * unit)
        .background(.white.opacity(0.55), in: RoundedRectangle(cornerRadius: 24 * unit, style: .continuous))
        .accessibilityHidden(true)
    }

    private func tile(_ symbol: String) -> some View {
        Image(systemName: symbol)
            .scaledFont(size: 44 * base, weight: .regular)
            .foregroundStyle(Self.ink)
            .frame(width: 80 * unit, height: 80 * unit)
            .background(.white.opacity(0.55), in: RoundedRectangle(cornerRadius: 22 * unit, style: .continuous))
            .accessibilityHidden(true)
    }

    // MARK: - Buttons

    private var buttons: some View {
        HStack(spacing: 33 * unit) {
            glassAction("Mulai Ulang", symbol: "arrow.counterclockwise", width: 490, action: restart)
            glassAction("Lanjutkan", symbol: "play", width: 740, action: resume)
        }
    }

    private func glassAction(_ title: LocalizedStringKey, symbol: String, width: CGFloat, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 22 * unit) {
                Image(systemName: symbol).scaledFont(size: 48 * base, weight: .regular)
                Text(title).scaledFont(size: 54 * base, weight: .medium)
            }
            .foregroundStyle(Self.navy)
            .lineLimit(isLarge ? 2 : 1)
            .multilineTextAlignment(.center)
            .minimumScaleFactor(0.6)
            .padding(.horizontal, 24 * unit)
            .frame(width: isLarge ? nil : width * unit)
            .frame(maxWidth: isLarge ? .infinity : nil, minHeight: 163 * unit)
            .glassSurface(in: Capsule())
            .contentShape(Capsule())
        }
        .buttonStyle(.tapSound)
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
