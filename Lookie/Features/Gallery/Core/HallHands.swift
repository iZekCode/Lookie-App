//
//  HallHands.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 09/11/26.
//

import CoreGraphics

// What the camera hands do in the hall: an open palm swiped sideways walks along, an open hand resting on a button presses it, and a fist held over the painting opens it.
nonisolated struct HallHands: Sendable {
    enum Event: Equatable, Sendable {
        case swipe(SwipeDetector.Swipe)
        case press(String)
    }

    // The id a held fist presses.
    static let paintingID = "painting"

    private(set) var dwell: (id: String, progress: Double)?
    private(set) var fistProgress: Double?

    private var swipe = SwipeDetector()
    private var hover = HoverDwell()
    private var fistHold = HoverDwell()

    // `targets` and `paintingFrame` are in view UV (0 to 1, y down); `settled` is false while the camera is still walking.
    mutating func update(_ hands: [HandState], dt: Double, now: Double, targets: [HoverTarget], paintingFrame: CGRect,
                         settled: Bool) -> [Event] {
        var events: [Event] = []
        if let direction = swipe.feed(hands, now: now) { events.append(.swipe(direction)) }

        let open = hands.filter { $0.tracking && $0.pose != .fist && !$0.isPointer }
        let hit = targets.first { target in open.contains { target.frame.contains(Self.point($0)) } }
        let pressed = hover.update(hoveredID: hit?.id, dt: dt)
        dwell = hover.progress.map { (id: $0.id, progress: $0.value) }
        if let pressed { events.append(.press(pressed)) }

        let fistOnPainting = settled && hands.contains {
            $0.tracking && $0.pose == .fist && !$0.isPointer && paintingFrame.contains(Self.point($0))
        }
        let held = fistHold.update(hoveredID: fistOnPainting ? Self.paintingID : nil, dt: dt)
        fistProgress = fistHold.progress?.value
        if held != nil { events.append(.press(Self.paintingID)) }
        return events
    }

    // Forgets every swipe and hold, and ignores presses until the hands move away; used when the page appears or goes.
    mutating func reset() {
        swipe.reset()
        hover.requireRelease()
        fistHold.requireRelease()
        dwell = nil
        fistProgress = nil
    }

    private static func point(_ hand: HandState) -> CGPoint {
        CGPoint(x: CGFloat(hand.position.x), y: CGFloat(hand.position.y))
    }
}
