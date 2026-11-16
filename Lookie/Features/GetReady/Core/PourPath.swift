//
//  PourPath.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 16/11/26.
//

import simd

// The path of the paint from an animal into the bucket (0 to 1, y down): it rises in an arc, comes down over the mouth of the bucket and falls straight onto the liquid.
nonisolated enum PourPath {
    // How much of the trip is the arc; the rest is the straight fall inside the bucket.
    static let arcShare: Float = 0.75

    static func point(from start: SIMD2<Float>, mouth: SIMD2<Float>, surface: SIMD2<Float>, t: Float, lift: Float) -> SIMD2<Float> {
        let t = min(max(t, 0), 1)
        if t <= arcShare {
            let u = t / arcShare
            let control = SIMD2(mouth.x, min(start.y, mouth.y) - lift)
            let near = start + (control - start) * u
            let far = control + (mouth - control) * u
            return near + (far - near) * u
        }
        return mouth + (surface - mouth) * ((t - arcShare) / (1 - arcShare))
    }
}
