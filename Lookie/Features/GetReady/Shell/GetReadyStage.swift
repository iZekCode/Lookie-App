//
//  GetReadyStage.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import CoreGraphics
import Foundation
import Observation

// Runs the Get ready page: wakes the camera, shows which parts of the upper body it sees, and moves on once both hands have caught an animal, filled their buckets and let go.
@MainActor
@Observable
final class GetReadyStage {
    private(set) var distance: DistanceGate.State = .noPerson
    private(set) var bodyFrame: BodyFrame?
    private(set) var handFrame: HandFrame?
    private(set) var aspect: CGFloat = 4.0 / 3.0
    private(set) var step: CalibrationStep = .opening
    private(set) var critters: [CalibrationCritter] = []
    private(set) var fills = Array(repeating: PaintBucketFill(), count: CalibrationFlow.bucketCount)
    private(set) var seenParts: Set<UpperBodyPart> = []
    private(set) var hasAdvanced = false

    @ObservationIgnored private var gate = DistanceGate()
    @ObservationIgnored private var flow = CalibrationFlow()
    @ObservationIgnored private var palms: [CalibrationHand] = []
    @ObservationIgnored private let camera: CameraStage
    @ObservationIgnored private let clock: () -> TimeInterval
    @ObservationIgnored private let onCue: (CalibrationCue) -> Void
    @ObservationIgnored private let speak: (String) -> Void
    @ObservationIgnored private let isSpeaking: () -> Bool
    @ObservationIgnored private var speaker = CalibrationSpeaker()
    @ObservationIgnored private let onAdvance: () -> Void

    var mode: GetReadyMode { GetReadyMode(camera.status) }
    var hint: DistanceHint { DistanceHint(distance) }
    var previewLayer: CameraPreviewLayer { camera.previewLayer }

    // What the note says now and which clip says it; nil while the eye opens and during the countdown.
    var line: CalibrationLine? {
        CalibrationNote.line(step: step, hint: hint, allPartsSeen: seenParts.count == UpperBodyPart.allCases.count,
                             animalsHeld: critters.allSatisfy(\.isHeld))
    }

    init(camera: CameraStage,
         clock: @escaping () -> TimeInterval = { ProcessInfo.processInfo.systemUptime },
         onCue: @escaping (CalibrationCue) -> Void = { _ in },
         speak: @escaping (String) -> Void = { _ in },
         isSpeaking: @escaping () -> Bool = { false },
         onAdvance: @escaping () -> Void) {
        self.camera = camera
        self.clock = clock
        self.onCue = onCue
        self.speak = speak
        self.isSpeaking = isSpeaking
        self.onAdvance = onAdvance
    }

    func begin() {
        gate = DistanceGate()
        var generator = SystemRandomNumberGenerator()
        speaker = CalibrationSpeaker()
        flow = CalibrationFlow(kinds: CalibrationPick.kinds(using: &generator),
                               seed: UInt64.random(in: .min ... .max, using: &generator), startedAt: clock())
        palms = []
        distance = .noPerson
        bodyFrame = nil
        handFrame = nil
        step = .opening
        critters = []
        fills = Array(repeating: PaintBucketFill(), count: CalibrationFlow.bucketCount)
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
        critters = flow.critters
        fills = flow.fills
        cues.forEach(onCue)
        if let clip = speaker.update(clip: line?.clip, at: clock(), isSpeaking: isSpeaking()) { speak(clip) }
        if step == .done { skip() }
    }

    // Leaves calibration for the painting page; used by the Lewati button and the touch-only notices.
    func skip() {
        guard !hasAdvanced else { return }
        hasAdvanced = true
        onAdvance()
    }
}
