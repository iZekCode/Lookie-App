//
//  CameraStage.swift
//  Rona
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Observation

// Starts and stops the camera, asks for permission, and passes hand and body frames to whichever page listens.
@MainActor
@Observable
final class CameraStage {
    private(set) var status: CameraStatus = .starting

    @ObservationIgnored let hands = HandFrameRelay()
    @ObservationIgnored private let source: FrameSource
    @ObservationIgnored private var bodyOwner: AnyObject?
    @ObservationIgnored private var starting = false

    var previewLayer: CameraPreviewLayer { source.previewLayer }
    var timelapse: CameraTimelapseRecorder { source.timelapse }

    init(source: FrameSource) {
        self.source = source
    }

    // Safe to call from every page: it does nothing while the camera runs or is being asked.
    func start() {
        guard !starting, !status.isRunning else { return }
        starting = true
        status = .starting
        source.onFrame = { [hands] frame in hands.send(frame) }
        source.startCamera { [weak self] result in
            self?.starting = false
            self?.status = result
        }
    }

    func stop() {
        source.stopCamera()
        starting = false
        status = .starting
    }

    // The newest page to ask gets the body frames; body tracking is on only while someone listens.
    func listenToBody(owner: AnyObject, _ listener: @escaping @MainActor @Sendable (BodyFrame) -> Void) {
        bodyOwner = owner
        source.onBody = listener
        source.bodyPoseEnabled = true
    }

    // A fading page may leave after the next one arrived, so only the current listener can stop it.
    func stopListeningToBody(owner: AnyObject) {
        guard bodyOwner === owner else { return }
        bodyOwner = nil
        source.onBody = nil
        source.bodyPoseEnabled = false
    }
}
