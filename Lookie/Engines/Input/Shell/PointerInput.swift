//
//  PointerInput.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 05/11/26.
//

import Foundation
import QuartzCore
import simd

// Lets fingers or the Pencil paint, up to two at once, one for each character.
final class PointerInput {
    private var tracker = PointerTracker()

    var isTouching: Bool { tracker.isTouching }

    func touch(id: Int = 0, at uv: SIMD2<Float>) { tracker.touch(id: id, at: uv) }
    func lift(id: Int) { tracker.lift(id: id) }
    func liftAll() { tracker.liftAll() }

    // The touch hands for this frame, one per finger on the screen.
    func hands(now: Double = CACurrentMediaTime()) -> [HandState] { tracker.hands(now: now) }
}
