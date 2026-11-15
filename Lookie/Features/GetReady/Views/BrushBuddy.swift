//
//  BrushBuddy.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 11/11/26.
//

import SwiftUI

// A little paint brush with a face that waits to be caught; it smiles wider and splashes paint once squeezed.
struct BrushBuddy: View {
    let color: Color
    let height: CGFloat
    var isHeld = false
    var isSqueezed = false

    @State private var bob = false

    var body: some View {
        ZStack {
            if isSqueezed { splash }
            brush
                .offset(y: isHeld ? 0 : (bob ? -height * 0.06 : height * 0.06))
                .rotationEffect(.degrees(isHeld ? -8 : 8))
                .scaleEffect(isSqueezed ? 1.12 : 1)
        }
        .frame(width: height, height: height)
        .animation(.spring(response: 0.35, dampingFraction: 0.55), value: isSqueezed)
        .onAppear {
            withAnimation(.easeInOut(duration: 0.9).repeatForever(autoreverses: true)) { bob = true }
        }
        .accessibilityHidden(true)
    }

    private var brush: some View {
        let w = height * 0.36
        let ink = Color(red: 0.25, green: 0.12, blue: 0.06)
        return VStack(spacing: 0) {
            ZStack {
                UnevenRoundedRectangle(topLeadingRadius: w * 0.5, bottomLeadingRadius: w * 0.12,
                                       bottomTrailingRadius: w * 0.12, topTrailingRadius: w * 0.5)
                    .fill(color)
                    .overlay(UnevenRoundedRectangle(topLeadingRadius: w * 0.5, bottomLeadingRadius: w * 0.12,
                                                    bottomTrailingRadius: w * 0.12, topTrailingRadius: w * 0.5)
                        .strokeBorder(ink, lineWidth: w * 0.07))
                face(width: w, ink: ink)
            }
            .frame(width: w, height: height * 0.42)
            Rectangle()
                .fill(Color(white: 0.82))
                .overlay(Rectangle().strokeBorder(ink, lineWidth: w * 0.07))
                .frame(width: w * 0.86, height: height * 0.1)
            UnevenRoundedRectangle(bottomLeadingRadius: w * 0.2, bottomTrailingRadius: w * 0.2)
                .fill(Color(red: 0.76, green: 0.5, blue: 0.28))
                .overlay(UnevenRoundedRectangle(bottomLeadingRadius: w * 0.2, bottomTrailingRadius: w * 0.2)
                    .strokeBorder(ink, lineWidth: w * 0.07))
                .frame(width: w * 0.5, height: height * 0.36)
        }
    }

    private func face(width w: CGFloat, ink: Color) -> some View {
        VStack(spacing: w * 0.1) {
            HStack(spacing: w * 0.22) {
                Circle().fill(ink).frame(width: w * 0.14)
                Circle().fill(ink).frame(width: w * 0.14)
            }
            Capsule()
                .trim(from: 0.5, to: 1)
                .stroke(ink, style: StrokeStyle(lineWidth: w * 0.07, lineCap: .round))
                .rotationEffect(.degrees(180))
                .frame(width: w * (isSqueezed ? 0.46 : 0.3), height: w * (isSqueezed ? 0.26 : 0.14))
        }
        .offset(y: w * 0.12)
    }

    private var splash: some View {
        ZStack {
            ForEach(0..<8, id: \.self) { i in
                let angle = Double(i) / 8 * 2 * .pi
                Circle()
                    .fill(color)
                    .frame(width: height * (i.isMultiple(of: 2) ? 0.16 : 0.1))
                    .offset(x: cos(angle) * height * 0.48, y: sin(angle) * height * 0.48 - height * 0.1)
            }
        }
        .transition(.scale(scale: 0.2).combined(with: .opacity))
    }
}

#Preview {
    HStack(spacing: 40) {
        BrushBuddy(color: .blue, height: 220)
        BrushBuddy(color: .orange, height: 220, isHeld: true, isSqueezed: true)
    }
    .padding(40)
    .background(.gray)
}
