//
//  GalleryHands.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 09/11/26.
//

import CoreGraphics

// What the camera hands do on the gallery wall: an open palm swiped sideways slides the wall, an open hand resting on an arrow presses it, and a fist held over a frame opens that painting.
nonisolated struct GalleryHands: Sendable {
    enum Event: Equatable, Sendable {
        case swipe(SwipeDetector.Swipe)
        case press(String)
    }

    private(set) var dwell: (id: String, progress: Double)?
    private(set) var fistHold: (id: String, progress: Double)?

    private var swipe = SwipeDetector()
    private var hover = HoverDwell()
    private var fist = HoverDwell()

    // `buttons` and `frames` are in view UV (0 to 1, y down); the frames are left out while the wall is sliding.
    mutating func update(_ hands: [HandState], dt: Double, now: Double, buttons: [HoverTarget], frames: [HoverTarget]) -> [Event] {
        var events: [Event] = []
        if let direction = swipe.feed(hands, now: now) { events.append(.swipe(direction)) }

        let open = hands.filter { $0.tracking && $0.pose != .fist && !$0.isPointer }
        let hit = buttons.first { target in open.contains { target.frame.contains(Self.point($0)) } }
        let pressed = hover.update(hoveredID: hit?.id, dt: dt)
        dwell = hover.progress.map { (id: $0.id, progress: $0.value) }
        if let pressed { events.append(.press(pressed)) }

        let closed = hands.filter { $0.tracking && $0.pose == .fist && !$0.isPointer }
        let held = frames.first { target in closed.contains { target.frame.contains(Self.point($0)) } }
        let opened = fist.update(hoveredID: held?.id, dt: dt)
        fistHold = fist.progress.map { (id: $0.id, progress: $0.value) }
        if let opened { events.append(.press(opened)) }
        return events
    }

    // Forgets every swipe and hold, and ignores presses until the hands move away; used when the page appears or goes.
    mutating func reset() {
        swipe.reset()
        hover.requireRelease()
        fist.requireRelease()
        dwell = nil
        fistHold = nil
    }

    private static func point(_ hand: HandState) -> CGPoint {
        CGPoint(x: CGFloat(hand.position.x), y: CGFloat(hand.position.y))
    }
}
