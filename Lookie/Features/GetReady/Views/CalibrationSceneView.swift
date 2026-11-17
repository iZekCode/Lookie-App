//
//  CalibrationSceneView.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 16/11/26.
//

import SceneKit
import SwiftUI

// A see-through 3D view that sits over the camera picture in calibration: one for the beret, one for the animals, the two buckets and the paint.
struct CalibrationSceneView: UIViewRepresentable {
    let scene: SCNScene
    let cameraNode: SCNNode

    func makeUIView(context: Context) -> SCNView {
        let view = SCNView(frame: .zero, options: nil)
        view.scene = scene
        view.pointOfView = cameraNode
        view.antialiasingMode = .multisampling4X
        view.rendersContinuously = true
        view.preferredFramesPerSecond = 60
        view.isPlaying = true
        view.allowsCameraControl = false
        view.isOpaque = false
        view.backgroundColor = .clear
        view.isUserInteractionEnabled = false
        return view
    }

    func updateUIView(_ view: SCNView, context: Context) {}
}

// A look at the 3D layers with made-up animals, two half-full buckets and a head, without a camera.
private struct CalibrationScenePreview: View {
    @State private var calibration = CalibrationScene()
    @State private var hat = CalibrationHatScene()

    var body: some View {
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
        return ZStack {
            Color.gray
            CalibrationSceneView(scene: hat.scene, cameraNode: hat.cameraNode)
            CalibrationSceneView(scene: calibration.scene, cameraNode: calibration.cameraNode)
                .onAppear {
                    for _ in 0..<120 {
                        hat.update(dt: 1.0 / 60, aspect: 1.43, step: .filling, head: SIMD2(0.5, 0.33), shoulderWidth: 0.17)
                        calibration.update(dt: 1.0 / 60, aspect: 1.43, step: .filling, critters: [ladybug, butterfly],
                                           fills: [left, right],
                                           bucketBases: CalibrationLayout.bucketCenters(halfWidth: CalibrationBucket.halfWidth, viewWidth: 1.43, aspect: 1.43)
                                               .map { SIMD2($0, 0.9) })
                    }
                }
        }
    }
}

#Preview(traits: .landscapeLeft) {
    CalibrationScenePreview()
}
