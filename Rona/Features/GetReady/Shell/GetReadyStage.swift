//
//  GetReadyStage.swift
//  Rona
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import CoreGraphics
import Foundation
import Observation

// Runs the Get ready page: wakes the camera, judges the distance from body frames, and moves on once the child holds still.
@MainActor
@Observable
final class GetReadyStage {
    private(set) var distance: DistanceGate.State = .noPerson
    private(set) var bodyFrame: BodyFrame?
    private(set) var aspect: CGFloat = 4.0 / 3.0
    private(set) var hasAdvanced = false

    @ObservationIgnored private var gate = DistanceGate()
    @ObservationIgnored private let camera: CameraStage
    @ObservationIgnored private let clock: () -> TimeInterval
    @ObservationIgnored private let onAdvance: () -> Void

    var mode: GetReadyMode { GetReadyMode(camera.status) }
    var hint: DistanceHint { DistanceHint(distance) }
    var previewLayer: CameraPreviewLayer { camera.previewLayer }

    init(camera: CameraStage,
         clock: @escaping () -> TimeInterval = { ProcessInfo.processInfo.systemUptime },
         onAdvance: @escaping () -> Void) {
        self.camera = camera
        self.clock = clock
        self.onAdvance = onAdvance
    }

    func begin() {
        gate = DistanceGate()
        distance = .noPerson
        bodyFrame = nil
        hasAdvanced = false
        camera.listenToBody(owner: self) { [weak self] frame in self?.receive(frame) }
        camera.start()
    }

    func end() {
        camera.stopListeningToBody(owner: self)
    }

    // Asks again when the child's parent comes back from Settings with the camera switched on.
    func retryCameraIfBlocked() {
        guard camera.status.isBlocked else { return }
        camera.start()
    }

    func receive(_ frame: BodyFrame) {
        guard !hasAdvanced else { return }
        bodyFrame = frame
        aspect = CGFloat(max(frame.imageAspect, 0.3))
        let shoulders = frame.shoulders
        distance = gate.update(shoulderWidth: shoulders?.width, centerX: shoulders?.centerX, at: clock())
        if distance == .ready { skip() }
    }

    // Also used by the Skip button and by the touch-only notices.
    func skip() {
        guard !hasAdvanced else { return }
        hasAdvanced = true
        onAdvance()
    }
}
