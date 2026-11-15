//
//  HandDots.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 12/11/26.
//

import SwiftUI

// A white dot on every point of every hand the camera sees (wrist, palm and finger joints), drawn over the camera picture of the same size; `opacity` makes the dots as bold or as faint as the page wants.
struct HandDots: View {
    let frame: HandFrame?
    let size: CGSize
    var opacity: Double = 1

    var body: some View {
        Canvas { context, _ in
            guard let frame else { return }
            let fill = ImageFill.rect(imageAspect: CGFloat(frame.imageAspect), in: size)
            let radius = size.height * 0.009
            for hand in frame.hands {
                for (index, joint) in hand.joints.enumerated() {
                    guard let joint else { continue }
                    let tip = Self.tips.contains(index)
                    let r = tip ? radius * 1.3 : radius
                    let center = ImageFill.point(joint, in: fill)
                    let dot = Path(ellipseIn: CGRect(x: center.x - r, y: center.y - r, width: r * 2, height: r * 2))
                    context.fill(dot, with: .color(.white))
                    context.stroke(dot, with: .color(.black.opacity(0.35)), lineWidth: 1.5)
                }
            }
        }
        .frame(width: size.width, height: size.height)
        .opacity(opacity)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private static let tips: Set<Int> = [HandJoint.thumbTip, .indexTip, .middleTip, .ringTip, .littleTip].reduce(into: []) { $0.insert($1.rawValue) }
}

#Preview {
    HandDots(frame: HandFrame(hands: [HandObservation(joints: HandJoint.allCases.map { SIMD2(0.3 + Float($0.rawValue) * 0.02, 0.4 + Float($0.rawValue % 4) * 0.05) }, confidence: 1)], imageAspect: 4.0 / 3.0),
             size: CGSize(width: 800, height: 600))
        .background(.gray)
}
