//
//  HandFilterDebugView.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 20/11/26.
//

import SwiftUI

// For grown-ups testing: tints the child green and other people red, marks dropped hands with red rings and the followed body with a yellow ring, over the camera picture of the same size.
struct HandFilterDebugView: View {
    let frame: HandFrame?
    let size: CGSize

    var body: some View {
        Canvas { context, _ in
            guard let frame, let debug = frame.debug else { return }
            let fill = ImageFill.rect(imageAspect: CGFloat(frame.imageAspect), in: size)
            if let mask = debug.childMask { drawMask(mask, in: fill, context: context) }
            let radius = size.height * 0.018
            for hand in debug.dropped {
                guard let wrist = hand[.wrist] else { continue }
                let center = ImageFill.point(wrist, in: fill)
                context.stroke(Path(ellipseIn: CGRect(x: center.x - radius, y: center.y - radius,
                                                      width: radius * 2, height: radius * 2)),
                               with: .color(.red), lineWidth: 4)
            }
            if let anchor = debug.childCenter {
                let center = ImageFill.point(anchor, in: fill)
                let r = radius * 2
                context.stroke(Path(ellipseIn: CGRect(x: center.x - r, y: center.y - r, width: r * 2, height: r * 2)),
                               with: .color(.yellow), lineWidth: 5)
            }
        }
        .frame(width: size.width, height: size.height)
        .overlay(alignment: .bottomLeading) { status }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    @ViewBuilder private var status: some View {
        if let debug = frame?.debug {
            Text(verbatim: "\(debug.mode.title) · \(debug.locked ? "locked" : "not locked") · kept \(frame?.hands.count ?? 0) · dropped \(debug.dropped.count)")
                .font(.system(size: 18, weight: .semibold, design: .monospaced))
                .foregroundStyle(.white)
                .padding(10)
                .background(.black.opacity(0.6), in: RoundedRectangle(cornerRadius: 10))
                .padding(16)
        }
    }

    private func drawMask(_ mask: PeopleMask, in fill: CGRect, context: GraphicsContext) {
        let cell = CGSize(width: fill.width / CGFloat(mask.width), height: fill.height / CGFloat(mask.height))
        var child = Path()
        var others = Path()
        for (i, label) in mask.labels.enumerated() where label != 0 {
            let rect = CGRect(x: fill.minX + CGFloat(i % mask.width) * cell.width,
                              y: fill.minY + CGFloat(i / mask.width) * cell.height,
                              width: cell.width + 0.5, height: cell.height + 0.5)
            if label == 1 { child.addRect(rect) } else { others.addRect(rect) }
        }
        context.fill(child, with: .color(.green.opacity(0.3)))
        context.fill(others, with: .color(.red.opacity(0.3)))
    }
}
