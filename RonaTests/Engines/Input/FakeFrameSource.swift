//
//  FakeFrameSource.swift
//  RonaTests
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Foundation
@testable import Rona

// A camera that only does what the test tells it, so no real camera is needed.
nonisolated final class FakeFrameSource: FrameSource, @unchecked Sendable {
    let previewLayer = CameraPreviewLayer()
    let timelapse = CameraTimelapseRecorder()
    var onFrame: (@MainActor @Sendable (HandFrame) -> Void)?
    var onBody: (@MainActor @Sendable (BodyFrame) -> Void)?
    var bodyPoseEnabled = false

    private(set) var startCalls = 0
    private(set) var stopCalls = 0
    private var completion: (@MainActor @Sendable (CameraStatus) -> Void)?

    func startCamera(completion: @escaping @MainActor @Sendable (CameraStatus) -> Void) {
        startCalls += 1
        self.completion = completion
    }

    func stopCamera() { stopCalls += 1 }

    @MainActor func finishStart(_ status: CameraStatus) { completion?(status) }

    @MainActor func sendHands(_ frame: HandFrame) { onFrame?(frame) }

    @MainActor func sendBody(_ frame: BodyFrame) { onBody?(frame) }
}
