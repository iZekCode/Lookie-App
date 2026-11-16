//
//  SqueezeHint.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 11/11/26.
//

import SwiftUI

// An open hand that closes into a fist and opens again, over and over, asking the child to squeeze the animal.
struct SqueezeHint: View {
    let size: CGFloat

    var body: some View {
        TimelineView(.periodic(from: .now, by: 0.55)) { context in
            let closed = Int(context.date.timeIntervalSinceReferenceDate / 0.55).isMultiple(of: 2)
            ZStack {
                if closed {
                    FistShape()
                        .fill(.white)
                        .overlay(FistShape().stroke(.black.opacity(0.75), lineWidth: size * 0.05))
                        .frame(width: size * 0.78, height: size * 0.78)
                        .transition(.scale(scale: 0.8).combined(with: .opacity))
                } else {
                    Image(systemName: "hand.raised.fill")
                        .font(.system(size: size * 0.82, weight: .regular))
                        .foregroundStyle(.white)
                        .shadow(color: .black.opacity(0.75), radius: size * 0.02)
                        .transition(.scale(scale: 1.15).combined(with: .opacity))
                }
            }
            .frame(width: size, height: size)
            .animation(.spring(response: 0.25, dampingFraction: 0.6), value: closed)
        }
        .accessibilityHidden(true)
    }
}

// A closed hand seen from the front: four curled fingers on top, the thumb folded across, a short wrist below.
struct FistShape: Shape {
    func path(in rect: CGRect) -> Path {
        let w = rect.width
        let h = rect.height
        func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: rect.minX + x * w, y: rect.minY + y * h) }
        var path = Path()
        path.addRoundedRect(in: CGRect(origin: p(0.14, 0.22), size: CGSize(width: 0.72 * w, height: 0.5 * h)),
                            cornerSize: CGSize(width: 0.16 * w, height: 0.16 * w))
        for i in 0..<4 {
            let x = 0.14 + CGFloat(i) * 0.18
            path.addRoundedRect(in: CGRect(origin: p(x, 0.12), size: CGSize(width: 0.18 * w, height: 0.3 * h)),
                                cornerSize: CGSize(width: 0.09 * w, height: 0.09 * w))
        }
        path.addRoundedRect(in: CGRect(origin: p(0.08, 0.42), size: CGSize(width: 0.56 * w, height: 0.17 * h)),
                            cornerSize: CGSize(width: 0.085 * h, height: 0.085 * h))
        path.addRoundedRect(in: CGRect(origin: p(0.3, 0.68), size: CGSize(width: 0.42 * w, height: 0.24 * h)),
                            cornerSize: CGSize(width: 0.06 * w, height: 0.06 * w))
        return path
    }
}

#Preview {
    SqueezeHint(size: 160).padding(40).background(.gray)
}
