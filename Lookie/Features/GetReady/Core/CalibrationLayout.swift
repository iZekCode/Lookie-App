//
//  CalibrationLayout.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 16/11/26.
//

import simd

// Where things sit on the camera picture during calibration (0 to 1, y down): where animals may fly, and the two bottom corners kept for the body figure and the bucket.
nonisolated enum CalibrationLayout {
    struct Corner: Sendable {
        let x: ClosedRange<Float>
        let y: ClosedRange<Float>

        func contains(_ point: SIMD2<Float>) -> Bool { x.contains(point.x) && y.contains(point.y) }
    }

    static let playX: ClosedRange<Float> = 0.10...0.90
    static let playY: ClosedRange<Float> = 0.20...0.78
    static let overlayCorner = Corner(x: 0...0.34, y: 0.58...1)
    static let bucketCorner = Corner(x: 0.66...1, y: 0.38...1)
    static let bucketMouth = SIMD2<Float>(0.85, 0.56)
    static let bucketBase = SIMD2<Float>(0.85, 0.80)

    static func isFlyable(_ point: SIMD2<Float>) -> Bool {
        playX.contains(point.x) && playY.contains(point.y)
            && !overlayCorner.contains(point) && !bucketCorner.contains(point)
    }

    // Whether a straight flight from one point to another stays where flying is allowed.
    static func isClear(from start: SIMD2<Float>, to end: SIMD2<Float>) -> Bool {
        let steps = max(Int(simd_length(end - start) / 0.003), 1)
        return (0...steps).allSatisfy { isFlyable(start + (end - start) * (Float($0) / Float(steps))) }
    }
}
