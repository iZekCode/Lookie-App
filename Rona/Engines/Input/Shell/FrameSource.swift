//
//  FrameSource.swift
//  Rona
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

// Anything that can hand out camera frames; the real one is PoseTracker, tests use a fake.
nonisolated protocol FrameSource: AnyObject {
    var previewLayer: CameraPreviewLayer { get }
    var onFrame: (@MainActor @Sendable (HandFrame) -> Void)? { get set }
    var onBody: (@MainActor @Sendable (BodyFrame) -> Void)? { get set }
    var bodyPoseEnabled: Bool { get set }
    var timelapse: CameraTimelapseRecorder { get }

    func startCamera(completion: @escaping @MainActor @Sendable (CameraStatus) -> Void)
    func stopCamera()
}

nonisolated extension PoseTracker: FrameSource {
    func startCamera(completion: @escaping @MainActor @Sendable (CameraStatus) -> Void) {
        start { status in
            switch status {
            case .running: completion(.running)
            case .denied: completion(.denied)
            case .unavailable: completion(.unavailable)
            }
        }
    }

    func stopCamera() { stop() }
}
