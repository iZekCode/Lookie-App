//
//  CalibrationLayout.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 16/11/26.
//

import simd

// Where things sit on the camera picture during calibration (0 to 1, y down): where animals may fly, and the bottom middle kept for the two buckets.
nonisolated enum CalibrationLayout {
    struct Zone: Sendable {
        let x: ClosedRange<Float>
        let y: ClosedRange<Float>

        func contains(_ point: SIMD2<Float>) -> Bool { x.contains(point.x) && y.contains(point.y) }
    }

    static let playX: ClosedRange<Float> = 0.10...0.90
    static let playY: ClosedRange<Float> = 0.20...0.78
    static let bucketZone = Zone(x: 0.18...0.82, y: 0.66...1)
    static func bucketCenters(halfWidth: Float, viewWidth: Float, aspect: Float) -> [Float] {
        let space = (viewWidth - 4 * halfWidth) / 3
        let left = 0.5 - viewWidth / (2 * max(aspect, 0.1))
        return [left + (space + halfWidth) / aspect, left + (2 * space + 3 * halfWidth) / aspect]
    }

    static func isFlyable(_ point: SIMD2<Float>) -> Bool {
        playX.contains(point.x) && playY.contains(point.y) && !bucketZone.contains(point)
    }

    static func isClear(from start: SIMD2<Float>, to end: SIMD2<Float>) -> Bool {
        let steps = max(Int(simd_length(end - start) / 0.003), 1)
        return (0...steps).allSatisfy { isFlyable(start + (end - start) * (Float($0) / Float(steps))) }
    }
}
