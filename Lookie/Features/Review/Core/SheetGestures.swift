//
//  SheetGestures.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Foundation
import simd

// Reads the hands over the sheet: a fist grabs a patch, two fists stretch, a fast open palm sweeps; letting go always releases.
nonisolated final class SheetGestures {
    nonisolated enum State: Equatable { case idle, grabbing, stretching, pushing, releasing }

    nonisolated enum Event: Equatable {
        case grabbed(SIMD2<Float>)
        case released(SIMD2<Float>)
        case pushed(SIMD2<Float>, strength: Float)
        case stretchStarted(SIMD2<Float>)
        case stretchEnded(SIMD2<Float>)
    }

    static let pushSpeed: Float = 1
    static let pushRadius: Float = 0.7
    static let repel: Float = 17
    static let drag: Float = 9
    static let rippleInterval: Float = 0.15

    private(set) var state: State = .idle
    private var grabs: [SheetGrab] = []
    private var rippleCooldown: [Int: Float] = [:]

    // Clears last frame's inputs and adds this frame's; call once per frame before the sheet steps.
    func update(hands: [SheetHand], dt: Float, solver: SheetSolver) -> [Event] {
        var events: [Event] = []
        solver.clearInputs()
        let before = state
        let middle = grabs.count >= 2 ? (grabs[0].anchor + grabs[1].anchor) / 2 : .zero
        let live = hands.filter(\.tracking)
        let fists = live.filter { $0.pose == .fist }

        grabs.removeAll { grab in
            guard !fists.contains(where: { $0.slot == grab.slot }) else { return false }
            solver.release(heaviness: 1)
            events.append(.released(grab.anchor))
            return true
        }

        for fist in fists where !grabs.contains(where: { $0.slot == fist.slot }) {
            if let grab = SheetGrab.make(slot: fist.slot, at: fist.position, solver: solver) {
                grabs.append(grab)
                events.append(.grabbed(fist.position))
            }
        }

        for k in grabs.indices {
            if let fist = fists.first(where: { $0.slot == grabs[k].slot }) { grabs[k].follow(fist.position, dt: dt) }
        }

        if !grabs.isEmpty {
            for k in grabs.indices { grabs[k].apply(to: solver) }
            state = grabs.count >= 2 ? .stretching : .grabbing
        } else {
            let pushed = push(with: live, dt: dt, solver: solver, events: &events)
            state = pushed ? .pushing : (solver.isSleeping ? .idle : .releasing)
        }
        if state == .stretching, before != .stretching, grabs.count >= 2 {
            events.append(.stretchStarted((grabs[0].anchor + grabs[1].anchor) / 2))
        } else if before == .stretching, state != .stretching {
            events.append(.stretchEnded(middle))
        }
        return events
    }

    // Forgets every hand and lets the sheet spring back, for when the page closes.
    func reset(solver: SheetSolver) {
        if !grabs.isEmpty { solver.release(heaviness: 1) }
        grabs.removeAll()
        rippleCooldown.removeAll()
        solver.clearInputs()
        state = solver.isSleeping ? .idle : .releasing
    }

    private func push(with hands: [SheetHand], dt: Float, solver: SheetSolver, events: inout [Event]) -> Bool {
        var pushed = false
        for hand in hands where hand.pose != .fist {
            let speed = simd_length(hand.velocity)
            let cooldown = (rippleCooldown[hand.slot] ?? 0) - dt
            rippleCooldown[hand.slot] = max(cooldown, 0)
            guard speed > Self.pushSpeed else { continue }
            let radius = Self.pushRadius
            var touched = false
            for i in 0..<solver.count {
                let offset = solver.position(i) - hand.position
                let distance = simd_length(offset)
                guard distance < radius else { continue }
                touched = true
                let f = (1 - distance / radius) * (1 - distance / radius)
                let away = distance > 1e-4 ? offset / distance : SIMD2<Float>(0, 1)
                solver.push(i, acceleration: (away * Self.repel + hand.velocity * Self.drag) * f)
            }
            guard touched else { continue }
            pushed = true
            if cooldown <= 0 {
                rippleCooldown[hand.slot] = Self.rippleInterval
                events.append(.pushed(hand.position, strength: min(speed / 4, 1)))
            }
        }
        return pushed
    }
}
