//
//  CelebrationView.swift
//  Lookie
//
//  Created by Rizki Laeli on 18/11/26.
//

import SwiftUI

// The reward when a child has traced the whole picture: the painting dims, confetti pops from the corners, a glass card bounces in with a party popper, and two big choices follow: keep painting, or finish and see the painting.
struct CelebrationView: View {
    let keepPainting: () -> Void
    let finish: () -> Void

    @State private var shown = false
    @State private var twinkle = false
    @State private var wiggle = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var typeSize
    @ScaledMetric(relativeTo: .largeTitle) private var growth: CGFloat = 1

    private static let sparkles: [(x: CGFloat, y: CGFloat, size: CGFloat, delay: Double)] = [
        (-0.46, -0.30, 70, 0), (0.45, -0.34, 56, 0.4), (-0.52, 0.10, 44, 0.8), (0.52, 0.16, 62, 0.2), (0.0, -0.52, 48, 0.6)]
    private static let gold = Color(red: 1, green: 0.8, blue: 0.2)

    var body: some View {
        GeometryReader { proxy in
            let scale = proxy.size.width / 1561
            ZStack {
                backdrop
                ConfettiBurst(still: reduceMotion)
                    .opacity(shown ? 1 : 0)
                cardHolder(scale: scale, height: proxy.size.height)
                    .scaleEffect(shown ? 1 : 0.4)
                    .opacity(shown ? 1 : 0)
                    .overlay { sparkleLayer(size: proxy.size, scale: scale) }
            }
            .frame(width: proxy.size.width, height: proxy.size.height)
        }
        .ignoresSafeArea()
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(.isModal)
        .onAppear {
            AccessibilityNotification.ScreenChanged(nil).post()
            withAnimation(reduceMotion ? .easeOut(duration: 0.3) : .spring(response: 0.7, dampingFraction: 0.55)) { shown = true }
            guard !reduceMotion else { return }
            withAnimation(.easeInOut(duration: 0.9).repeatForever(autoreverses: true)) { twinkle = true }
            withAnimation(.easeInOut(duration: 0.7).repeatForever(autoreverses: true)) { wiggle = true }
        }
    }

    private var backdrop: some View {
        ZStack {
            Color.black.opacity(shown ? 0.4 : 0)
            Circle().fill(Color(red: 1, green: 0.78, blue: 0.86).opacity(0.55)).frame(width: 520).blur(radius: 90).offset(x: -380, y: -200)
            Circle().fill(Color(red: 1, green: 0.9, blue: 0.6).opacity(0.5)).frame(width: 560).blur(radius: 100).offset(x: 400, y: 160)
            Circle().fill(Color(red: 0.72, green: 0.86, blue: 1).opacity(0.5)).frame(width: 420).blur(radius: 90).offset(x: 300, y: -260)
        }
        .opacity(shown ? 1 : 0)
        .contentShape(Rectangle())
        .onTapGesture {}
        .accessibilityHidden(true)
    }

    // With the biggest accessibility text sizes the card scrolls instead of running off the screen.
    @ViewBuilder private func cardHolder(scale: CGFloat, height: CGFloat) -> some View {
        if typeSize.isAccessibilitySize {
            ScrollView { card(scale: scale).padding(.vertical, 24 * scale) }
                .scrollBounceBehavior(.basedOnSize)
                .frame(maxHeight: height)
        } else {
            card(scale: scale)
        }
    }

    // Sized like the other glass dialogs: the words follow Larger Text by themselves, the box only grows a little so it always fits.
    private func card(scale: CGFloat) -> some View {
        let grown = min(Theme.grown(growth), 1.3)
        return VStack(spacing: 24 * scale * grown) {
            popper(scale: scale)
            Text("Hore! Kamu Berhasil!")
                .font(Theme.signFont(size: Theme.FontSize.title * scale))
                .foregroundStyle(.black)
                .boldened(.black, by: 1.2 * scale)
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .minimumScaleFactor(0.6)
                .accessibilityAddTraits(.isHeader)
            Text("Lukisanmu sudah selesai!")
                .font(Theme.signFont(size: Theme.FontSize.body * scale))
                .foregroundStyle(.black.opacity(0.75))
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .minimumScaleFactor(0.6)
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 32 * scale) { buttons(scale: scale) }
                VStack(spacing: 20 * scale) { buttons(scale: scale) }
            }
        }
        .padding(.horizontal, 64 * scale * grown)
        .padding(.vertical, 44 * scale * grown)
        .frame(maxWidth: 900 * scale * grown)
        .glassPanel(cornerRadius: 52 * scale)
    }

    @ViewBuilder private func buttons(scale: CGFloat) -> some View {
        GlassButton(title: "Lanjut Melukis", width: 240 * scale, action: keepPainting)
        GlassButton(title: "Selesai", width: 240 * scale, action: finish)
    }

    // A big party popper that wiggles with joy.
    private func popper(scale: CGFloat) -> some View {
        Text("🎉")
            .font(.system(size: (typeSize.isAccessibilitySize ? 70 : 110) * scale))
            .minimumScaleFactor(0.5)
            .rotationEffect(.degrees(wiggle ? 8 : -8))
            .scaleEffect(wiggle ? 1.08 : 0.95)
            .shadow(color: Self.gold.opacity(0.6), radius: 18 * scale)
            .accessibilityHidden(true)
    }

    private func sparkleLayer(size: CGSize, scale: CGFloat) -> some View {
        ZStack {
            ForEach(Self.sparkles.indices, id: \.self) { index in
                let spark = Self.sparkles[index]
                SparkleShape()
                    .fill(Self.gold)
                    .overlay(SparkleShape().stroke(.white.opacity(0.9), lineWidth: 2))
                    .frame(width: spark.size * scale * 1.6, height: spark.size * scale * 1.6)
                    .scaleEffect(twinkle ? 1 : 0.5)
                    .opacity(twinkle ? 1 : 0.35)
                    .animation(.easeInOut(duration: 0.9).repeatForever(autoreverses: true).delay(spark.delay), value: twinkle)
                    .offset(x: spark.x * size.width, y: spark.y * size.height)
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

#Preview(traits: .landscapeLeft) {
    CelebrationView(keepPainting: {}, finish: {})
        .background(.cyan)
}
