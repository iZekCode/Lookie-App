//
//  VoiceGuide.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 12/11/26.
//

import Foundation
import simd

// Decides what the spoken guide says next from what the child's hands really do on the outline.
nonisolated struct VoiceGuide: Sendable {
    let route: GuideRoute
    private(set) var covered: [Bool]
    private(set) var coveredCount = 0
    private(set) var accuracy: PathAccuracy
    private(set) var leadSlot: Int?
    private var tracks = [GuideHandTrack(slot: 0), GuideHandTrack(slot: 1)]
    private var partCovered: [Int]
    private var partFinished: [Bool]
    private var settle: Float = 0
    private var elapsed: Float = 0
    private var sinceCue = GuidePacing.baseGap
    private var sinceGain = Float.infinity
    private var sincePraise = Float.infinity
    private var sinceNamed = Float.infinity
    private var namedSide: GuideSide?
    private var handsGone: Float = 0
    private var stuckFor: Float = 0
    private var bestDistance = Float.infinity
    private var gainedSincePraise = 0
    private var locked = false
    private var goalSaid = false
    private var announcedAlmost = false
    private var announcedFinished = false
    private var partDoneDue = false
    private var lastOpening: GuideClip?
    private var lastMove: (group: GuideDirection.Group, age: Float)?
    private var strayRatio: Float = 0.3
    private var movingSpeed: Float = 0.6

    init?(lines: [[SIMD2<Float>]]) {
        guard let route = GuideRoute(lines: lines) else { return nil }
        self.route = route
        accuracy = PathAccuracy(route: route)
        covered = Array(repeating: false, count: route.count)
        partCovered = Array(repeating: 0, count: route.parts.count)
        partFinished = Array(repeating: false, count: route.parts.count)
    }

    // What the child has traced and already heard, small enough to keep on disk.
    struct Memory: Codable, Equatable, Sendable {
        var covered: [Bool]
        var partFinished: [Bool]
        var accuracy: PathAccuracy.Memory
        var goalSaid: Bool
        var announcedAlmost: Bool
        var announcedFinished: Bool
        var strayRatio: Float
        var movingSpeed: Float
    }

    var memory: Memory {
        Memory(covered: covered, partFinished: partFinished, accuracy: accuracy.memory, goalSaid: goalSaid,
               announcedAlmost: announcedAlmost, announcedFinished: announcedFinished,
               strayRatio: strayRatio, movingSpeed: movingSpeed)
    }

    // Goes on from where an earlier guide stopped; a memory of another outline changes nothing.
    mutating func restore(_ memory: Memory) {
        guard memory.covered.count == covered.count, memory.partFinished.count == partFinished.count,
              accuracy.restore(memory.accuracy) else { return }
        covered = memory.covered
        coveredCount = covered.count { $0 }
        partCovered = route.parts.map { part in covered[part].count { $0 } }
        partFinished = memory.partFinished
        goalSaid = memory.goalSaid
        announcedAlmost = memory.announcedAlmost
        announcedFinished = memory.announcedFinished
        strayRatio = memory.strayRatio
        movingSpeed = memory.movingSpeed
    }

    var progress: Float { Float(coveredCount) / Float(route.count) }

    var isFinished: Bool { announcedFinished }

    // Call every frame with the camera hands only; the accuracy never counts a finger on the screen.
    mutating func recordAccuracy(hands: [GuideHandInput]) {
        for slot in tracks.map(\.slot) {
            let hand = hands.first { $0.slot == slot }
            accuracy.record(slot: slot, position: hand?.position ?? .zero, painting: (hand?.tracking ?? false) && (hand?.painting ?? false))
        }
    }

    // Call every frame; `speaking` is true while a clip is still playing. Returns clips to play now, or nil to stay quiet.
    mutating func update(dt rawDT: Float, hands: [GuideHandInput], speaking: Bool) -> GuideCue? {
        let dt = min(max(rawDT, 0), 0.1)
        elapsed += dt
        sinceCue += dt
        sinceGain += dt
        sincePraise += dt
        sinceNamed += dt
        lastMove?.age += dt
        for index in tracks.indices {
            let slot = tracks[index].slot
            tracks[index].observe(hands.first { $0.slot == slot && $0.tracking }, dt: dt)
        }
        let active = tracks.filter(\.isTracking)
        if active.isEmpty {
            handsGone += dt
            settle = GuidePacing.settle
            stuckFor = 0
            bestDistance = .infinity
        } else {
            handsGone = 0
        }
        if !announcedFinished { cover(with: hands) }
        if sinceGain > GuidePacing.praiseFresh { gainedSincePraise = 0 }

        var lead: GuideHandTrack?
        if !active.isEmpty {
            if settle > 0 {
                settle -= dt
                return nil
            }
            lead = chooseLead(among: active)
            if let lead {
                learn(from: lead, dt: dt)
                watchProgress(of: lead, dt: dt)
            }
        }

        guard !speaking, !announcedFinished else { return nil }
        if progress >= GuidePacing.finishedAt {
            announcedFinished = true
            return say([.finished], lead: lead)
        }
        guard elapsed >= GuidePacing.startDelay else { return nil }
        guard goalSaid else {
            goalSaid = true
            return say([.goal], lead: lead)
        }
        guard let lead else { return reminder(raising: handsGone) }
        let pan = active.count > 1 ? (lead.slot == 0 ? -GuidePacing.sidePan : GuidePacing.sidePan) : 0

        if sinceCue >= GuidePacing.milestoneGap {
            if partDoneDue {
                partDoneDue = false
                return say([.partDone, .nextPart], lead: lead)
            }
            if progress >= GuidePacing.almostAt, !announcedAlmost {
                announcedAlmost = true
                return say([.almostDone], lead: lead)
            }
        }
        if coveredCount == 0, !lead.painting { return reminder(guiding: lead) }

        let gap = GuidePacing.baseGap * GuidePacing.patience(movingSpeed: movingSpeed)
        guard sinceCue >= gap else { return nil }
        if Float(gainedSincePraise) * GuideRoute.spacing >= GuidePacing.praiseEvery, sincePraise >= GuidePacing.praiseGap {
            gainedSincePraise = 0
            sincePraise = 0
            return say([.praise], lead: lead)
        }
        if let corner = turnAhead(of: lead) { return say([corner], lead: lead, pan: pan) }
        if stuckFor >= GuidePacing.baseStall * GuidePacing.patience(movingSpeed: movingSpeed), let clip = steer(lead) {
            return say([clip], lead: lead, pan: pan)
        }
        return nil
    }

    // MARK: Reading the hands

    private var tolerance: Float { GuidePacing.tolerance(strayRatio: strayRatio) }

    // Only a fist (a hand that is really painting) leaves a mark on the line; a hand hovering over it does not.
    private mutating func cover(with hands: [GuideHandInput]) {
        let radius = GuidePacing.hitRadius * tolerance
        var gained = 0
        for hand in hands where hand.tracking && hand.painting {
            var own = 0
            for index in route.samples.indices where !covered[index] && simd_distance(route.samples[index], hand.position) < radius {
                covered[index] = true
                own += 1
                partCovered[route.part(of: index)] += 1
            }
            if own > 0, !locked {
                leadSlot = hand.slot
                locked = true
            }
            gained += own
        }
        guard gained > 0 else { return }
        coveredCount += gained
        gainedSincePraise += gained
        sinceGain = 0
        stuckFor = 0
        for (part, range) in route.parts.enumerated() where !partFinished[part]
            && Float(partCovered[part]) >= GuidePacing.lineDoneAt * Float(range.count) {
            partFinished[part] = true
            if partFinished.contains(false) { partDoneDue = true }
        }
    }

    // The hand that first painted on the line keeps the talking; before that, the busier of the raised hands has it.
    private mutating func chooseLead(among hands: [GuideHandTrack]) -> GuideHandTrack? {
        if locked, let slot = leadSlot {
            if let mine = hands.first(where: { $0.slot == slot }) { return mine }
            guard let other = hands.first, tracks.first(where: { $0.slot == slot })?.lostFor ?? 0 >= GuidePacing.handLost else { return nil }
            leadSlot = other.slot
            return other
        }
        let current = hands.first { $0.slot == leadSlot }
        let busiest = hands.max { $0.activity < $1.activity }
        if let current, let busiest, busiest.slot != current.slot, busiest.activity <= current.activity * 1.6 + 0.15 {
            return current
        }
        leadSlot = busiest?.slot
        return busiest
    }

    private mutating func learn(from lead: GuideHandTrack, dt: Float) {
        guard lead.painting, lead.activity > 0.25, let near = route.nearest(to: lead.position) else { return }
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

    private mutating func say(_ clips: [GuideClip], lead: GuideHandTrack?, pan: Float = 0) -> GuideCue {
        sinceCue = 0
        stuckFor = 0
        bestDistance = lead.flatMap { route.nearest(to: $0.position, where: { !covered[$0] })?.distance } ?? .infinity
        var out = clips
        if case .move(let direction, _, _)? = clips.first {
            lastMove = (direction.group, 0)
            if let lead {
                let side = GuideSide(slot: lead.slot)
                if namedSide != side || sinceNamed >= GuidePacing.nameAgain {
                    out.insert(.hand(side), at: 0)
                    namedSide = side
                    sinceNamed = 0
                }
            }
        }
        if case .raiseHand(let side)? = clips.first {
            namedSide = side
            sinceNamed = 0
        }
        return GuideCue(clips: out, pan: pan)
    }

    private mutating func reminder(raising gone: Float) -> GuideCue? {
        guard gone >= (coveredCount == 0 ? 2 : 6) else { return nil }
        let side = leadSlot.map { GuideSide(slot: $0) } ?? .right
        return opening(.raiseHand(side), lead: nil)
    }

    private mutating func reminder(guiding lead: GuideHandTrack) -> GuideCue? {
        let far = simd_distance(lead.position, route.samples[0]) > GuidePacing.aimRadius
        return opening(far ? .aimAtStart : .makeFist, lead: lead)
    }

    private mutating func opening(_ clip: GuideClip, lead: GuideHandTrack?) -> GuideCue? {
        let wait = lastOpening == clip ? GuidePacing.reminderGap : GuidePacing.openingGap
        guard sinceCue >= wait else { return nil }
        lastOpening = clip
        return say([clip], lead: lead)
    }

    private func again(_ direction: GuideDirection) -> Bool {
        guard let lastMove else { return false }
        return lastMove.group == direction.group && lastMove.age < GuidePacing.sameDirectionWithin
    }

    // Off the line: go toward the nearest bit still to trace. On it with an open hand: close it. On it painting: follow the line the way there is more left to trace.
    private func steer(_ hand: GuideHandTrack) -> GuideClip? {
        guard let target = route.nearest(to: hand.position, where: { !covered[$0] }) else { return nil }
        if target.distance > GuidePacing.hitRadius * tolerance {
            let direction = GuideDirection(vector: route.samples[target.index] - hand.position)
            return .move(direction, little: target.distance < GuidePacing.smallDistance, again: again(direction))
        }
        guard hand.painting else { return .makeFist }
        let forward = travelsForward(from: target.index, hand: hand)
        guard let direction = route.direction(at: target.index, forward: forward, span: 8) else { return nil }
        return .move(direction, little: route.straightRun(from: target.index, forward: forward) < GuidePacing.smallRun,
                     again: again(direction))
    }

    // A hand following the line that is about to meet a bend hears the new way before it gets there.
    private func turnAhead(of hand: GuideHandTrack) -> GuideClip? {
        guard hand.painting, hand.activity > 0.15,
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
