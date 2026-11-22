//
//  CalibrationSceneView.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 16/11/26.
//

import RealityKit
import SwiftUI

// A see-through 3D view that sits over the camera picture in calibration: one for the beret, one for the animals, the two buckets and the paint. Each scene stays in its own view for good.
struct CalibrationSceneView: View {
    let root: Entity

    var body: some View {
        RealityView { content in
            content.camera = .virtual
            content.renderingEffects.antialiasing = .multisample4X
            content.add(root)
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

// A look at the 3D layers with made-up animals, two half-full buckets and a head, without a camera.
private struct CalibrationScenePreview: View {
    @State private var calibration = CalibrationScene()
    @State private var hat = CalibrationHatScene()
    @State private var driver = FrameDriver()

    var body: some View {
        ZStack {
            Color.gray
            CalibrationSceneView(root: hat.root)
            CalibrationSceneView(root: calibration.root)
        }
        .task {
            await CalibrationModels.shared.preload()
            await RealityCastModels.shared.preload()
            var generator = SplitMix64(seed: 3)
            var ladybug = CalibrationCritter(kind: .ladybug, start: SIMD2(0.35, 0.5), using: &generator)
            var butterfly = CalibrationCritter(kind: .butterfly, start: SIMD2(0.62, 0.42), using: &generator)
            ladybug.isHeld = true
            ladybug.fistFrames = 6
            butterfly.isHeld = true
            butterfly.fistFrames = 6
            ladybug.bucket = 0
            butterfly.bucket = 1
            var left = PaintBucketFill()
            left.pour(.ladybug, dt: 3)
            var right = PaintBucketFill()
            right.pour(.butterfly, dt: 1.8)
            let bases = CalibrationLayout.bucketCenters(halfWidth: CalibrationBucket.halfWidth, viewWidth: 1.43, aspect: 1.43)
                .map { SIMD2($0, 0.9) }
            driver.onFrame = { dt in
                hat.update(dt: Float(dt), aspect: 1.43, step: .filling, head: SIMD2(0.5, 0.33), shoulderWidth: 0.17)
                calibration.update(dt: Float(dt), aspect: 1.43, step: .filling, critters: [ladybug, butterfly],
                                   fills: [left, right], bucketBases: bases)
            }
            driver.start()
        }
    }
}

#Preview(traits: .landscapeLeft) {
    CalibrationScenePreview()
}
