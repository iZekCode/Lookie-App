//
//  GalleryHandStage.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 09/11/26.
//

import Observation
import QuartzCore

// Reads the camera hands for the gallery wall every screen refresh and tells the page about swipes and presses.
@Observable
final class GalleryHandStage {
    // A camera hand drawn over the wall, in view UV.
    struct Cursor: Identifiable, Equatable {
        var slot: Int
        var position: SIMD2<Float>
        var fist: Bool
        var id: Int { slot }
    }

    private(set) var cursors: [Cursor] = []
    private(set) var dwell: (id: String, progress: Double)?
    private(set) var fistHold: (id: String, progress: Double)?

    @ObservationIgnored var onSwipe: ((SwipeDetector.Swipe) -> Void)?
    @ObservationIgnored var onPress: ((String) -> Void)?
    @ObservationIgnored var buttons: [HoverTarget] = []
    @ObservationIgnored var frames: [HoverTarget] = []

    @ObservationIgnored private let frameDriver = FrameDriver()
    @ObservationIgnored private let hands = HandInput()
    @ObservationIgnored private var galleryHands = GalleryHands()

    init() {
        galleryHands.reset()
        frameDriver.onFrame = { [weak self] dt in self?.tick(dt: Float(dt)) }
    }

    func start() {
        galleryHands.reset()
        frameDriver.start()
    }

    func stop() {
        frameDriver.stop()
        hands.reset()
        galleryHands.reset()
        dwell = nil
        fistHold = nil
        cursors = []
    }

    func ingest(_ frame: HandFrame) { hands.ingest(frame) }

    private func tick(dt: Float) {
        let now = CACurrentMediaTime()
        let states = hands.advance(dt: dt, now: now)
        let events = galleryHands.update(states, dt: Double(dt), now: now, buttons: buttons, frames: frames)
        let ring = galleryHands.dwell
        if ring?.id != dwell?.id || ring?.progress != dwell?.progress { dwell = ring }
        let hold = galleryHands.fistHold
        if hold?.id != fistHold?.id || hold?.progress != fistHold?.progress { fistHold = hold }
        let next = states.filter(\.tracking).map { Cursor(slot: $0.slot, position: $0.position, fist: $0.pose == .fist) }
        if next != cursors { cursors = next }
        for event in events {
            switch event {
            case .swipe(let direction): onSwipe?(direction)
            case .press(let id): onPress?(id)
            }
        }
    }
}
