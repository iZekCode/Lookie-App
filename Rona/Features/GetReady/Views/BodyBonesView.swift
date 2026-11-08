//
//  BodyBonesView.swift
//  Rona
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import SwiftUI

// What the camera sees of the shoulders and arms, drawn over the picture so the child sees themself being found.
struct BodyBonesView: View {
    let frame: BodyFrame?

    private static let links: [(BodyJoint, BodyJoint)] = [
        (.leftShoulder, .rightShoulder), (.leftShoulder, .leftElbow), (.leftElbow, .leftWrist),
        (.rightShoulder, .rightElbow), (.rightElbow, .rightWrist), (.neck, .leftShoulder), (.neck, .rightShoulder),
    ]

    var body: some View {
        Canvas { context, size in
            guard let frame else { return }
            func point(_ joint: BodyJoint) -> CGPoint? {
                guard let p = frame[joint] else { return nil }
                return CGPoint(x: CGFloat(p.location.x) * size.width, y: CGFloat(p.location.y) * size.height)
            }
            var bones = Path()
            for (a, b) in Self.links {
                guard let pa = point(a), let pb = point(b) else { continue }
                bones.move(to: pa)
                bones.addLine(to: pb)
            }
            context.stroke(bones, with: .color(Theme.paint), style: StrokeStyle(lineWidth: 6, lineCap: .round))
            for joint in BodyJoint.allCases {
                guard let p = point(joint) else { continue }
                context.fill(Path(ellipseIn: CGRect(x: p.x - 7, y: p.y - 7, width: 14, height: 14)), with: .color(.white))
            }
        }
    }
}
