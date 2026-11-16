//
//  SkeletonOutline.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import CoreGraphics

// The head and shoulders to sit or stand in, as wide as the middle of the distance the gate accepts.
nonisolated enum SkeletonOutline {
    static var shoulderFraction: CGFloat { CGFloat((DistanceGate.nearWidth + DistanceGate.farWidth) / 2) }

    static func path(in rect: CGRect) -> CGPath {
        let shoulderWidth = shoulderFraction * rect.width
        let centerX = rect.midX
        let shoulderY = rect.minY + rect.height * 0.62
        let headRadius = shoulderWidth * 0.3
        let left = centerX - shoulderWidth / 2
        let right = centerX + shoulderWidth / 2
        let neckY = shoulderY - headRadius * 0.7

        let path = CGMutablePath()
        path.addEllipse(in: CGRect(x: centerX - headRadius, y: shoulderY - headRadius * 3.1,
                                   width: headRadius * 2, height: headRadius * 2.3))
        path.move(to: CGPoint(x: left, y: rect.maxY))
        path.addLine(to: CGPoint(x: left, y: shoulderY + headRadius))
        path.addQuadCurve(to: CGPoint(x: centerX, y: neckY), control: CGPoint(x: left, y: neckY))
        path.addQuadCurve(to: CGPoint(x: right, y: shoulderY + headRadius), control: CGPoint(x: right, y: neckY))
        path.addLine(to: CGPoint(x: right, y: rect.maxY))
        return path
    }
}
