//
//  HandFilter.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 20/11/26.
//

import simd

// Keeps the child's hands and body from one camera picture, in whichever of the three ways `mode` says, and notes what it dropped.
nonisolated struct HandFilter: Sendable {
    var mode: HandFilterMode = .bodyLock {
        didSet { if mode != oldValue { reset() } }
    }

    private var personLock = PersonLock()
    private var maskLock = MaskLock()
    private var maskPicker = MaskHandPicker()
    private var maskVersion = -1
    private var childLabel: UInt8?
    private var shownMask: PeopleMask?

    // `mask` is the newest people mask and a number that goes up with each new one; it can be a few pictures old.
    mutating func filter(hands: [HandObservation], bodies: [BodyFrame], mask: (PeopleMask, version: Int)?,
                         aspect: Float, at time: Double) -> (hands: HandFrame, body: BodyFrame?) {
        let child = personLock.update(bodies: bodies, at: time)
        let body: BodyFrame?
        if mode == .original {
            body = bodies.first
        } else {
            body = personLock.isLocked ? child : bodies.max { ($0.shoulders?.width ?? 0) < ($1.shoulders?.width ?? 0) }
        }

        let kept: [HandObservation]
        var debug = HandFilterDebug(mode: mode, locked: false, dropped: [])
        switch mode {
        case .original:
            kept = hands
        case .bodyLock:
            kept = HandPicker.pick(hands, body: child, aspect: aspect)
            debug.locked = personLock.isLocked
            debug.childCenter = personLock.anchor
        case .personMask:
            if let (newMask, version) = mask, version != maskVersion {
                maskVersion = version
                childLabel = maskLock.update(newMask, at: time)
                shownMask = Self.childAndOthers(newMask, child: childLabel)
            }
            let latest = maskVersion >= 0 ? mask?.0 : nil
            kept = maskPicker.pick(hands, mask: latest, child: childLabel, aspect: aspect, at: time)
            debug.locked = maskLock.isLocked
            debug.childMask = shownMask
        }
        debug.dropped = hands.filter { hand in !kept.contains { $0.joints == hand.joints } }
        return (HandFrame(hands: kept, imageAspect: aspect, debug: debug), body)
    }

    mutating func reset() {
        personLock.reset()
        maskLock.reset()
        maskPicker.reset()
        maskVersion = -1
        childLabel = nil
        shownMask = nil
    }

    // The mask with the child as 1 and everyone else as 2, for drawing.
    static func childAndOthers(_ mask: PeopleMask, child: UInt8?) -> PeopleMask {
        PeopleMask(width: mask.width, height: mask.height,
                   labels: mask.labels.map { $0 == 0 ? 0 : ($0 == child ? 1 : 2) })
    }
}
