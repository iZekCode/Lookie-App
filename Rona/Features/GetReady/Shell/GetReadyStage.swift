//
//  GetReadyStage.swift
//  Rona
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import CoreGraphics
import Foundation
import Observation

// Runs the Get ready page: wakes the camera, shows which parts of the upper body it sees, and moves on once both hands hold a brush.
@MainActor
@Observable
final class GetReadyStage {
    private(set) var distance: DistanceGate.State = .noPerson
    private(set) var bodyFrame: BodyFrame?
    private(set) var handFrame: HandFrame?
    private(set) var aspect: CGFloat = 4.0 / 3.0
    private(set) var step: CalibrationStep = .setup
    private(set) var brushes: [CalibrationBrush] = []
    private(set) var seenParts: Set<UpperBodyPart> = []
    private(set) var hasAdvanced = false

    @ObservationIgnored private var gate = DistanceGate()
    @ObservationIgnored private var flow = CalibrationFlow()
    @ObservationIgnored private var palms: [CalibrationHand] = []
    @ObservationIgnored private let camera: CameraStage
    @ObservationIgnored private let clock: () -> TimeInterval
    @ObservationIgnored private let onCue: (CalibrationCue) -> Void
    @ObservationIgnored private let onAdvance: () -> Void

    var mode: GetReadyMode { GetReadyMode(camera.status) }
    var hint: DistanceHint { DistanceHint(distance) }
    var previewLayer: CameraPreviewLayer { camera.previewLayer }

    init(camera: CameraStage,
         clock: @escaping () -> TimeInterval = { ProcessInfo.processInfo.systemUptime },
         onCue: @escaping (CalibrationCue) -> Void = { _ in },
         onAdvance: @escaping () -> Void) {
        self.camera = camera
        self.clock = clock
        self.onCue = onCue
        self.onAdvance = onAdvance
    }

    func begin() {
        gate = DistanceGate()
        flow = CalibrationFlow()
        palms = []
        distance = .noPerson
        bodyFrame = nil
        handFrame = nil
        step = .setup
        brushes = []
        seenParts = []
        hasAdvanced = false
        camera.listenToBody(owner: self) { [weak self] frame in self?.receive(frame) }
        camera.hands.listen(owner: self) { [weak self] frame in self?.receive(frame) }
        camera.start()
    }

    func end() {
        camera.stopListeningToBody(owner: self)
        camera.hands.stopListening(owner: self)
    }

    // The grown-up taps this once the iPad stands and the child steps back.
    func startLooking() {
        flow.start(at: clock())
        step = flow.step
    }

    // Asks again when the child's parent comes back from Settings with the camera switched on.
    func retryCameraIfBlocked() {
        guard camera.status.isBlocked else { return }
        camera.start()
    }

    func receive(_ frame: HandFrame) {
        guard !hasAdvanced else { return }
        handFrame = frame
        palms = frame.hands.compactMap { hand in
            PalmReading(hand, aspect: frame.imageAspect).map {
                CalibrationHand(position: $0.palm, isFist: $0.extendedFingers == 0)
            }
        }
    }

    func receive(_ frame: BodyFrame) {
        guard !hasAdvanced else { return }
        bodyFrame = frame
        aspect = CGFloat(max(frame.imageAspect, 0.3))
        let shoulders = frame.shoulders
        distance = gate.update(shoulderWidth: shoulders?.width, centerX: shoulders?.centerX, at: clock())

        let wrists = [frame[.leftWrist], frame[.rightWrist]].compactMap { $0?.location }
        seenParts = UpperBodyPart.seen(in: frame, palms: palms.map(\.position), aspect: frame.imageAspect)
        let reading = CalibrationReading(
            inBand: DistanceHint(distance).isInBand,
            allPartsSeen: seenParts.count == UpperBodyPart.allCases.count,
            head: frame[.nose]?.location,
            leftShoulder: frame[.leftShoulder]?.location,
            rightShoulder: frame[.rightShoulder]?.location,
            hands: CalibrationHand.spots(palms: palms, wrists: wrists, aspect: frame.imageAspect),
            aspect: frame.imageAspect)
        let cues = flow.update(reading, at: clock())
        step = flow.step
        brushes = flow.brushes
        cues.forEach(onCue)
        if step == .done { skip() }
    }

    // The Lewati button: on the iPad stand guide it moves on to looking through the camera; on any later step it leaves calibration.
    func leaveStep() {
        if step == .setup { startLooking() } else { skip() }
    }

    // Leaves calibration for the painting page; also used by the touch-only notices.
    func skip() {
        guard !hasAdvanced else { return }
        hasAdvanced = true
        onAdvance()
    }
}
