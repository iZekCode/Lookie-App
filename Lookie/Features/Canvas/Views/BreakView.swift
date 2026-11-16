//
//  BreakView.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 16/11/26.
//

import SwiftUI

// A calm glass panel that appears after a long stretch of painting: a floating flower, a few kind words, a rest countdown, and a way back to the painting. It never blocks the child for long and never uses warning colours.
struct BreakView: View {
    var hasArtwork = true
    let seeArtwork: () -> Void
    let carryOn: () -> Void

    @State private var restEndsAt: Date?
    @State private var floats = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ScaledMetric(relativeTo: .largeTitle) private var growth: CGFloat = 1

    var body: some View {
        GeometryReader { proxy in
            let scale = proxy.size.width / 1561
            let grown = Theme.grown(growth)
            ZStack {
                backdrop
                VStack(spacing: 28 * scale * grown) {
                    flower(scale: scale * grown)
                    TimelineView(.periodic(from: .now, by: 1)) { context in
                        content(scale: scale * grown, now: context.date)
                    }
                }
                .padding(.horizontal, 72 * scale * grown)
                .padding(.vertical, 44 * scale * grown)
                .frame(maxWidth: 1000 * scale * grown)
                .glassPanel(cornerRadius: 64 * scale)
            }
            .onAppear {
                guard !reduceMotion else { return }
                withAnimation(.easeInOut(duration: 2.6).repeatForever(autoreverses: true)) { floats = true }
            }
        }
        .ignoresSafeArea()
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(.isModal)
        .onAppear { AccessibilityNotification.ScreenChanged(nil).post() }
    }

    // Soft pastel clouds of colour behind the glass, over a dimmed painting.
    private var backdrop: some View {
        ZStack {
            Color.black.opacity(0.35)
            Circle().fill(Color(red: 1, green: 0.78, blue: 0.86).opacity(0.55)).frame(width: 520).blur(radius: 90).offset(x: -380, y: -200)
            Circle().fill(Color(red: 0.72, green: 0.86, blue: 1).opacity(0.55)).frame(width: 560).blur(radius: 100).offset(x: 400, y: 160)
            Circle().fill(Color(red: 0.86, green: 0.97, blue: 0.78).opacity(0.45)).frame(width: 420).blur(radius: 90).offset(x: 300, y: -260)
        }
        .contentShape(Rectangle())
        .onTapGesture {}
        .accessibilityHidden(true)
    }

    @ViewBuilder
    private func content(scale: CGFloat, now: Date) -> some View {
        let left = restEndsAt.map { BreakClock.secondsLeft(until: $0, now: now) }
        VStack(spacing: 24 * scale) {
            Text(left == 0 ? "Istirahat selesai!" : "Waktunya Istirahat Sebentar! 🌼")
                .font(Theme.signFont(size: Theme.FontSize.title * scale))
                .foregroundStyle(.black)
                .boldened(.black, by: 1.2 * scale)
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .minimumScaleFactor(0.6)
            Text(left == nil ? "Kamu hebat sekali! Yuk istirahatkan tangan dan matamu sebentar." :
                    left == 0 ? "Tangan dan matamu sudah segar. Mau melukis lagi?" : "Tarik napas pelan-pelan, lemaskan tanganmu.")
                .font(Theme.signFont(size: Theme.FontSize.body * scale))
                .foregroundStyle(.black.opacity(0.75))
                .multilineTextAlignment(.center)
                .lineLimit(3)
                .minimumScaleFactor(0.6)
            if let left, left > 0 { countdown(left, scale: scale) }
            buttons(left: left, scale: scale)
        }
        .animation(.easeInOut(duration: 0.3), value: left)
    }

    private func countdown(_ left: Int, scale: CGFloat) -> some View {
        let progress = BreakClock.restProgress(secondsLeft: left)
        return ZStack {
            Circle().stroke(.white.opacity(0.5), lineWidth: 16 * scale)
            Circle()
                .trim(from: 0, to: progress)
                .stroke(Color(red: 1, green: 0.62, blue: 0.75), style: StrokeStyle(lineWidth: 16 * scale, lineCap: .round))
                .rotationEffect(.degrees(-90))
            Text(String(format: "%d:%02d", left / 60, left % 60))
                .font(Theme.signFont(size: Theme.FontSize.title * scale))
                .foregroundStyle(.black)
                .monospacedDigit()
        }
        .frame(width: 170 * scale, height: 170 * scale)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Sisa waktu istirahat"))
        .accessibilityValue(Text(String(format: "%d:%02d", left / 60, left % 60)))
    }

    @ViewBuilder
    private func buttons(left: Int?, scale: CGFloat) -> some View {
        HStack(spacing: 32 * scale) {
            if hasArtwork { GlassButton(title: "Lihat Lukisanku", width: 380 * scale, action: seeArtwork) }
            if left == nil {
                GlassButton(title: "Aku Siap Istirahat!", width: 440 * scale) {
                    restEndsAt = Date().addingTimeInterval(BreakClock.restLength)
                }
            } else if left == 0 {
                GlassButton(title: "Ayo Melukis Lagi", width: 440 * scale, action: carryOn)
            }
        }
    }

    // A cute flower made of glass petals that floats up and down and smiles.
    private func flower(scale: CGFloat) -> some View {
        let petal = Color(red: 1, green: 0.74, blue: 0.84)
        return ZStack {
            ForEach(0..<6, id: \.self) { index in
                Capsule()
                    .fill(LinearGradient(colors: [.white.opacity(0.95), petal], startPoint: .top, endPoint: .bottom))
                    .overlay(Capsule().stroke(.white.opacity(0.8), lineWidth: 2 * scale))
                    .frame(width: 70 * scale, height: 104 * scale)
                    .offset(y: -58 * scale)
                    .rotationEffect(.degrees(Double(index) * 60))
                    .shadow(color: petal.opacity(0.5), radius: 8 * scale, y: 4 * scale)
            }
            Circle()
                .fill(RadialGradient(colors: [Color(red: 1, green: 0.97, blue: 0.6), Color(red: 1, green: 0.82, blue: 0.3)],
                                     center: .topLeading, startRadius: 2, endRadius: 80 * scale))
                .frame(width: 92 * scale, height: 92 * scale)
                .overlay(Circle().stroke(.white.opacity(0.7), lineWidth: 2 * scale))
            HStack(spacing: 22 * scale) {
                Circle().fill(Theme.ink).frame(width: 10 * scale, height: 10 * scale)
                Circle().fill(Theme.ink).frame(width: 10 * scale, height: 10 * scale)
            }
            .offset(y: -6 * scale)
            Capsule().fill(Theme.ink).frame(width: 22 * scale, height: 8 * scale).offset(y: 16 * scale)
        }
        .frame(width: 240 * scale, height: 240 * scale)
        .offset(y: floats ? -10 * scale : 10 * scale)
        .accessibilityHidden(true)
    }
}

#Preview(traits: .landscapeLeft) {
    BreakView(seeArtwork: {}, carryOn: {})
        .background(.cyan)
}
