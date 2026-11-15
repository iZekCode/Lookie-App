//
//  PainterHat.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 11/11/26.
//

import SwiftUI

// A soft felt painter's beret, tilted to one side with a little stalk and a leather band, put on the child's head once the iPad finds them.
struct PainterHat: View {
    let width: CGFloat

    private static let felt = Color(red: 0.62, green: 0.08, blue: 0.16)
    private static let feltLight = Color(red: 0.86, green: 0.24, blue: 0.3)
    private static let feltDark = Color(red: 0.32, green: 0.03, blue: 0.08)
    private static let band = Color(red: 0.2, green: 0.1, blue: 0.07)

    var body: some View {
        let w = width
        let h = width * 0.6
        ZStack(alignment: .topLeading) {
            Ellipse()
                .fill(LinearGradient(colors: [Self.band, Color(red: 0.36, green: 0.2, blue: 0.13), Self.band],
                                     startPoint: .leading, endPoint: .trailing))
                .frame(width: w * 0.64, height: h * 0.2)
                .position(x: w * 0.52, y: h * 0.8)
            dome(w: w, h: h)
                .fill(RadialGradient(colors: [Self.feltLight, Self.felt, Self.feltDark],
                                     center: UnitPoint(x: 0.38, y: 0.25), startRadius: 0, endRadius: w * 0.62))
            dome(w: w, h: h)
                .stroke(Self.feltDark.opacity(0.8), lineWidth: w * 0.012)
            Ellipse()
                .fill(.white.opacity(0.22))
                .frame(width: w * 0.3, height: h * 0.14)
                .blur(radius: w * 0.03)
                .rotationEffect(.degrees(-14))
                .position(x: w * 0.36, y: h * 0.24)
            dome(w: w, h: h)
                .stroke(Self.feltDark.opacity(0.55), lineWidth: w * 0.06)
                .blur(radius: w * 0.03)
                .clipShape(dome(w: w, h: h))
            stalk(w: w, h: h)
            Ellipse()
                .fill(Color(red: 0.2, green: 0.55, blue: 0.95).opacity(0.85))
                .frame(width: w * 0.07, height: h * 0.07)
                .position(x: w * 0.7, y: h * 0.42)
            Ellipse()
                .fill(Color(red: 1, green: 0.75, blue: 0.1).opacity(0.85))
                .frame(width: w * 0.05, height: h * 0.05)
                .position(x: w * 0.76, y: h * 0.47)
        }
        .frame(width: w, height: h)
        .rotationEffect(.degrees(-8))
        .shadow(color: .black.opacity(0.4), radius: w * 0.03, y: w * 0.025)
        .accessibilityHidden(true)
    }

    // The puffy top, drooping lower on the left like a beret pulled to one side.
    private func dome(w: CGFloat, h: CGFloat) -> Path {
        Path { path in
            path.move(to: CGPoint(x: w * 0.02, y: h * 0.66))
            path.addCurve(to: CGPoint(x: w * 0.52, y: h * 0.1),
                          control1: CGPoint(x: -w * 0.02, y: h * 0.3), control2: CGPoint(x: w * 0.22, y: h * 0.08))
            path.addCurve(to: CGPoint(x: w * 0.99, y: h * 0.5),
                          control1: CGPoint(x: w * 0.8, y: h * 0.12), control2: CGPoint(x: w * 1.0, y: h * 0.28))
            path.addCurve(to: CGPoint(x: w * 0.02, y: h * 0.66),
                          control1: CGPoint(x: w * 0.97, y: h * 0.78), control2: CGPoint(x: w * 0.3, y: h * 0.86))
            path.closeSubpath()
        }
    }

    private func stalk(w: CGFloat, h: CGFloat) -> some View {
        Path { path in
            path.move(to: CGPoint(x: w * 0.5, y: h * 0.13))
            path.addQuadCurve(to: CGPoint(x: w * 0.53, y: -h * 0.02), control: CGPoint(x: w * 0.49, y: h * 0.04))
            path.addQuadCurve(to: CGPoint(x: w * 0.565, y: h * 0.12), control: CGPoint(x: w * 0.575, y: h * 0.02))
            path.closeSubpath()
        }
        .fill(LinearGradient(colors: [Self.felt, Self.feltDark], startPoint: .top, endPoint: .bottom))
    }
}

#Preview {
    PainterHat(width: 300).padding(80).background(.gray)
}
