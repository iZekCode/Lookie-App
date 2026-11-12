//
//  VoiceGuide.swift
//  Rona
//
//  Created by Filbert Naldo Wijaya on 12/11/26.
//

import Foundation
import simd

// Decides, frame by frame, what the spoken guide should say next from where the child's hands are, not from a fixed script.
// Both hands are followed; the voice talks about one at a time (the busier one) and is panned to that hand's side.
nonisolated struct VoiceGuide: Sendable {
    let route: GuideRoute
    private(set) var covered: [Bool]
    private(set) var coveredCount = 0
    private(set) var leadSlot: Int?
    private var tracks = [GuideHandTrack(slot: 0), GuideHandTrack(slot: 1)]
    private var partCovered: [Int]
    private var partFinished: [Bool]
    private var settle = GuidePacing.startDelay
    private var sinceCue = GuidePacing.baseGap
    private var stuckFor: Float = 0
    private var bestDistance = Float.infinity
    private var challenge: Float = 0
    private var started = false
    private var announcedAlmost = false
    private var announcedFinished = false
    private var lineJustDone = false
    private var nextPartDue = false
    private var praised = 0
    private var coveredAtPraise = 0
    private var lastMove: (group: GuideDirection.Group, age: Float)?
    private var strayRatio: Float = 0.3
    private var movingSpeed: Float = 0.6

    init?(lines: [[SIMD2<Float>]]) {
        guard let route = GuideRoute(lines: lines) else { return nil }
        self.route = route
        covered = Array(repeating: false, count: route.count)
        partCovered = Array(repeating: 0, count: route.parts.count)
        partFinished = Array(repeating: false, count: route.parts.count)
    }

    // The share of the outline the hands have passed over, 0 to 1.
    var progress: Float { Float(coveredCount) / Float(route.count) }

    var isFinished: Bool { announcedFinished }

    // Call every frame; `speaking` is true while a clip is still playing. Returns a clip to play now, or nil to stay quiet.
    mutating func update(dt rawDT: Float, hands: [GuideHandInput], speaking: Bool) -> GuideCue? {
        let dt = min(max(rawDT, 0), 0.1)
        sinceCue += dt
        lastMove?.age += dt
        for index in tracks.indices {
            let slot = tracks[index].slot
            tracks[index].observe(hands.first { $0.slot == slot && $0.tracking }, dt: dt)
        }
        let active = tracks.filter(\.isTracking)
        guard !active.isEmpty else {
            settle = GuidePacing.settle
            leadSlot = nil
            stuckFor = 0
            bestDistance = .infinity
            return nil
        }
        cover(with: active)
        if settle > 0 {
            settle -= dt
            return nil
        }
        guard !announcedFinished else { return nil }
        chooseLead(among: active, dt: dt)
        guard let lead = active.first(where: { $0.slot == leadSlot }) else { return nil }
        learn(from: lead, dt: dt)
        watchProgress(of: lead, dt: dt)

        guard !speaking else { return nil }
        let pan = active.count > 1 ? (lead.slot == 0 ? -GuidePacing.sidePan : GuidePacing.sidePan) : 0
        if progress >= GuidePacing.finishedAt {
            announcedFinished = true
            return say(.finished, lead: lead)
        }
        let gap = GuidePacing.baseGap * GuidePacing.patience(movingSpeed: movingSpeed)
        guard sinceCue >= gap else { return nil }

        if !started {
            started = true
            return say(.start, lead: lead)
        }
        if progress >= GuidePacing.almostAt, !announcedAlmost {
            announcedAlmost = true
            return say(.almostDone, lead: lead)
        }
        if lineJustDone {
            lineJustDone = false
            nextPartDue = true
            return say(.lineDone, lead: lead)
        }
        if Float(coveredCount - coveredAtPraise) * GuideRoute.spacing >= GuidePacing.praiseEvery {
            coveredAtPraise = coveredCount
            praised += 1
            return say(.praise(praised), lead: lead)
        }
        if let corner = turnAhead(of: lead) { return say(corner, lead: lead, pan: pan) }
        if stuckFor >= GuidePacing.baseStall * GuidePacing.patience(movingSpeed: movingSpeed) {
            if nextPartDue {
                nextPartDue = false
                return say(.nextPart, lead: lead)
            }
            if let clip = steer(lead) { return say(clip, lead: lead, pan: pan) }
        }
        return nil
    }

    // MARK: Reading the hands

    private var tolerance: Float { GuidePacing.tolerance(strayRatio: strayRatio) }

    private mutating func cover(with hands: [GuideHandTrack]) {
        let radius = GuidePacing.hitRadius * tolerance
        var gained = 0
        for hand in hands {
            for index in route.samples.indices where !covered[index] && simd_distance(route.samples[index], hand.position) < radius {
                covered[index] = true
                gained += 1
                partCovered[route.part(of: index)] += 1
            }
        }
        guard gained > 0 else { return }
        coveredCount += gained
        stuckFor = 0
        for (part, range) in route.parts.enumerated() where !partFinished[part]
            && Float(partCovered[part]) >= GuidePacing.lineDoneAt * Float(range.count) {
            partFinished[part] = true
            lineJustDone = partFinished.contains(false)
        }
    }

    private mutating func chooseLead(among hands: [GuideHandTrack], dt: Float) {
        guard hands.count > 1 else {
            leadSlot = hands[0].slot
            challenge = 0
            return
        }
        guard let current = hands.first(where: { $0.slot == leadSlot }), let other = hands.first(where: { $0.slot != leadSlot }) else {
            leadSlot = hands.max { $0.activity < $1.activity }?.slot
            return
        }
        if other.activity > current.activity * 1.6 + 0.15 {
            challenge += dt
            if challenge >= 0.8 {
                leadSlot = other.slot
                challenge = 0
            }
        } else {
            challenge = max(0, challenge - dt)
        }
    }

    // Slowly learns how far this child strays and how fast they move, so the path widens and the pauses stretch when they need it.
    private mutating func learn(from lead: GuideHandTrack, dt: Float) {
        guard lead.activity > 0.25, let near = route.nearest(to: lead.position) else { return }
        let off: Float = near.distance > GuidePacing.hitRadius ? 1 : 0
        strayRatio += (off - strayRatio) * (1 - exp(-dt / 15))
        movingSpeed += (lead.activity - movingSpeed) * (1 - exp(-dt / 10))
    }

    // Trembling in place is not progress: only a hand that gets clearly closer to what is left to trace stops the clock.
    private mutating func watchProgress(of lead: GuideHandTrack, dt: Float) {
        guard let target = route.nearest(to: lead.position, where: { !covered[$0] }) else { return }
        if target.distance < bestDistance - GuidePacing.progressStep {
            bestDistance = target.distance
            stuckFor = 0
        } else {
            if bestDistance == .infinity { bestDistance = target.distance }
            stuckFor += dt
        }
    }

    // MARK: Choosing what to say

    private mutating func say(_ clip: GuideClip, lead: GuideHandTrack, pan: Float = 0) -> GuideCue {
        sinceCue = 0
        stuckFor = 0
        bestDistance = route.nearest(to: lead.position, where: { !covered[$0] })?.distance ?? .infinity
        if case .move(let direction, _, _) = clip { lastMove = (direction.group, 0) }
        return GuideCue(clip: clip, pan: pan)
    }

    private func again(_ direction: GuideDirection) -> Bool {
        guard let lastMove else { return false }
        return lastMove.group == direction.group && lastMove.age < GuidePacing.sameDirectionWithin
    }

    // Off the line: go toward the nearest bit still to trace. On it: follow the line the way there is more left to trace.
    private func steer(_ hand: GuideHandTrack) -> GuideClip? {
        guard let target = route.nearest(to: hand.position, where: { !covered[$0] }) else { return nil }
        if target.distance > GuidePacing.hitRadius * tolerance {
            let direction = GuideDirection(vector: route.samples[target.index] - hand.position)
            return .move(direction, little: target.distance < GuidePacing.smallDistance, again: again(direction))
        }
        let forward = travelsForward(from: target.index, hand: hand)
        guard let direction = route.direction(at: target.index, forward: forward, span: 8) else { return nil }
        return .move(direction, little: route.straightRun(from: target.index, forward: forward) < GuidePacing.smallRun,
                     again: again(direction))
    }

    // A hand following the line that is about to meet a bend hears the new way before it gets there.
    private func turnAhead(of hand: GuideHandTrack) -> GuideClip? {
        guard hand.activity > 0.15,
              let target = route.nearest(to: hand.position, where: { !covered[$0] }),
              target.distance <= GuidePacing.hitRadius * tolerance else { return nil }
        let forward = travelsForward(from: target.index, hand: hand)
        let bend = route.advance(target.index, by: forward ? 10 : -10)
        guard let now = route.direction(at: target.index, forward: forward),
              let next = route.direction(at: bend, forward: forward),
              now.group != next.group else { return nil }
        return .move(next, little: route.straightRun(from: bend, forward: forward) < GuidePacing.smallRun, again: false)
    }

    private func travelsForward(from index: Int, hand: GuideHandTrack) -> Bool {
        let ahead = freeRun(from: index, forward: true)
        let behind = freeRun(from: index, forward: false)
        guard ahead >= 4, behind >= 4, hand.activity > 0.2 else { return ahead >= behind }
        let tangent = route.samples[route.advance(index, by: 3)] - route.samples[route.advance(index, by: -3)]
        return simd_dot(hand.velocity, tangent) >= 0
    }

    private func freeRun(from index: Int, forward: Bool) -> Int {
        var current = index
        var length = 0
        while length < 40 {
            let next = route.advance(current, by: forward ? 1 : -1)
            guard next != current, next != index, !covered[next] else { break }
            current = next
            length += 1
        }
        return length
    }
}
