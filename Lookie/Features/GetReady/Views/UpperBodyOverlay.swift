//
//  UpperBodyOverlay.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 11/11/26.
//

import SwiftUI

// A see-through figure with raised open hands for the child to sit or stand in; each piece is red until the iPad sees that part of the body, then green.
struct UpperBodyOverlay: View {
    let seen: Set<UpperBodyPart>
    let shoulderWidth: CGFloat
    let shoulderCenter: CGPoint

    static let found = Color(red: 0.2, green: 0.85, blue: 0.4)
    static let missing = Color(red: 0.86, green: 0.2, blue: 0.27)

    var body: some View {
        let w = shoulderWidth
        let c = shoulderCenter
        func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: c.x + x * w, y: c.y + y * w) }
        return ZStack(alignment: .topLeading) {
            limb(.leftUpperArm, from: p(-0.42, 0.12), to: p(-0.95, 0.1), thickness: 0.24)
            limb(.rightUpperArm, from: p(0.42, 0.12), to: p(0.95, 0.1), thickness: 0.24)
            limb(.leftForearm, from: p(-0.95, 0.1), to: p(-1.0, -0.7), thickness: 0.21)
            limb(.rightForearm, from: p(0.95, 0.1), to: p(1.0, -0.7), thickness: 0.21)
            piece(.torso, UnevenRoundedRectangle(topLeadingRadius: 0.22 * w, bottomLeadingRadius: 0.08 * w,
                                                 bottomTrailingRadius: 0.08 * w, topTrailingRadius: 0.22 * w))
                .frame(width: 0.92 * w, height: 1.0 * w)
                .position(p(0, 0.5))
            piece(.head, Circle())
                .frame(width: 0.6 * w, height: 0.6 * w)
                .position(p(0, -0.5))
            hand(.leftHand, at: p(-1.02, -0.98), mirrored: false)
            hand(.rightHand, at: p(1.02, -0.98), mirrored: true)
        }
        .animation(.easeOut(duration: 0.2), value: seen)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func color(_ part: UpperBodyPart) -> Color { seen.contains(part) ? Self.found : Self.missing }

    private func piece(_ part: UpperBodyPart, _ shape: some InsettableShape) -> some View {
        shape
            .fill(color(part).opacity(0.7))
            .overlay(shape.strokeBorder(.black.opacity(0.85), lineWidth: 0.045 * shoulderWidth))
    }

    private func limb(_ part: UpperBodyPart, from a: CGPoint, to b: CGPoint, thickness: CGFloat) -> some View {
        let length = hypot(b.x - a.x, b.y - a.y) + thickness * shoulderWidth
        let angle = Angle(radians: atan2(b.y - a.y, b.x - a.x))
        return piece(part, Capsule())
            .frame(width: length, height: thickness * shoulderWidth)
            .rotationEffect(angle)
            .position(x: (a.x + b.x) / 2, y: (a.y + b.y) / 2)
    }

    private func hand(_ part: UpperBodyPart, at point: CGPoint, mirrored: Bool) -> some View {
        let size = 0.5 * shoulderWidth
        return ZStack {
            Image(systemName: "hand.raised.fill")
                .font(.system(size: size * 1.08, weight: .black))
                .foregroundStyle(.black.opacity(0.85))
            Image(systemName: "hand.raised.fill")
                .font(.system(size: size, weight: .regular))
                .foregroundStyle(color(part))
        }
        .scaleEffect(x: mirrored ? -1 : 1)
        .position(point)
    }
}

#Preview {
    UpperBodyOverlay(seen: [.head, .torso, .leftUpperArm, .leftForearm, .rightHand],
                     shoulderWidth: 240, shoulderCenter: CGPoint(x: 500, y: 420))
        .frame(width: 1000, height: 800)
        .background(.gray)
}
