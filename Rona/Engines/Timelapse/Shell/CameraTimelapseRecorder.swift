//
//  CameraTimelapseRecorder.swift
//  Rona
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import CoreImage
import CoreVideo
import Foundation
import ImageIO
import os

// Takes the camera snapshots: the camera offers every frame, and while recording one every so often is shrunk and kept in memory as a JPEG. It does nothing while the feature is switched off.
nonisolated final class CameraTimelapseRecorder: @unchecked Sendable {
    static let maxSide: CGFloat = 360

    private let enabled: Bool
    private let state = OSAllocatedUnfairLock(initialState: (recording: false, buffer: CameraTimelapseBuffer()))
    private let context = CIContext(options: [.cacheIntermediates: false])
    private let colorSpace = CGColorSpaceCreateDeviceRGB()

    init(isEnabled: Bool = CameraTimelapse.isEnabled) {
        enabled = isEnabled
    }

    // On while the canvas page shows; off on every other page, and the frames so far are kept.
    var isRecording: Bool {
        get { state.withLock { $0.recording } }
        set { state.withLock { $0.recording = newValue && enabled } }
    }

    // A new painting: forget the frames so far.
    func reset() { state.withLock { $0.buffer.reset() } }

    // What was recorded so far; nil when nothing was.
    func snapshot() -> CameraTimelapse? {
        let frames = state.withLock { $0.buffer.frames }
        return frames.isEmpty ? nil : CameraTimelapse(frames: frames)
    }

    // Called on the camera queue with every frame, upright and mirrored like the preview.
    func offer(_ pixelBuffer: CVPixelBuffer, at time: Double) {
        guard enabled, state.withLock({ $0.recording && $0.buffer.isDue(at: time) }) else { return }
        var image = CIImage(cvPixelBuffer: pixelBuffer)
        let side = max(image.extent.width, image.extent.height)
        if side > Self.maxSide {
            let scale = Self.maxSide / side
            image = image.transformed(by: CGAffineTransform(scaleX: scale, y: scale))
        }
        guard let jpeg = context.jpegRepresentation(of: image, colorSpace: colorSpace,
                                                    options: [kCGImageDestinationLossyCompressionQuality as CIImageRepresentationOption: 0.6])
        else { return }
        state.withLock { $0.buffer.append(jpeg, at: time) }
    }
}
