//
//  CalibrationSceneView.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 16/11/26.
//

import SceneKit
import SwiftUI

// The see-through 3D view that sits over the camera picture in calibration.
struct CalibrationSceneView: UIViewRepresentable {
    let calibration: CalibrationScene

    func makeUIView(context: Context) -> SCNView {
        let view = SCNView(frame: .zero, options: nil)
        view.scene = calibration.scene
        view.pointOfView = calibration.cameraNode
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

// A look at the 3D layer with made-up animals, a half-full bucket and a head, without a camera.
private struct CalibrationScenePreview: View {
    @State private var calibration = CalibrationScene()

    var body: some View {
        var generator = SplitMix64(seed: 3)
        var ladybug = CalibrationCritter(kind: .ladybug, start: SIMD2(0.35, 0.5), using: &generator)
        var butterfly = CalibrationCritter(kind: .butterfly, start: SIMD2(0.62, 0.42), using: &generator)
        for index in 0..<2 {
            if index == 0 { ladybug.isHeld = true; ladybug.fistFrames = 6 } else { butterfly.isHeld = true; butterfly.fistFrames = 6 }
        }
        var fill = PaintBucketFill()
        fill.pour(.ladybug, dt: 3)
        fill.pour(.butterfly, dt: 1.8)
        return ZStack {
            Color.gray
            TimelineView(.animation) { _ in
                CalibrationSceneView(calibration: calibration)
                    .onAppear {
                        for _ in 0..<120 {
                            calibration.update(dt: 1.0 / 60, aspect: 1.43, step: .filling, critters: [ladybug, butterfly],
                                               fill: fill, head: SIMD2(0.5, 0.33), shoulderWidth: 0.17, bucketBase: SIMD2(0.8, 0.9))
                        }
                    }
            }
        }
    }
}

#Preview(traits: .landscapeLeft) {
    CalibrationScenePreview()
}
