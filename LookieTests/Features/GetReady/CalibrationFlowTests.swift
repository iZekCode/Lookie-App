//
//  CalibrationFlowTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 11/11/26.
//

import Testing
import simd
@testable import Lookie

struct CalibrationFlowTests {
    private let left = SIMD2<Float>(0.42, 0.6)
    private let right = SIMD2<Float>(0.58, 0.6)

    private func reading(inBand: Bool = true, head: Bool = true, hands: [CalibrationHand] = []) -> CalibrationReading {
        CalibrationReading(inBand: inBand, allPartsSeen: head, head: head ? SIMD2(0.5, 0.35) : nil,
                           leftShoulder: left, rightShoulder: right, hands: hands, aspect: 1.5)
    }

    private func found() -> CalibrationFlow {
        var flow = CalibrationFlow()
        flow.update(reading(), at: 1.3)
        flow.update(reading(), at: 1.4)
        flow.update(reading(), at: 2.3)
        return flow
    }

    private func hand(_ p: SIMD2<Float>, fist: Bool = false) -> CalibrationHand { CalibrationHand(position: p, isFist: fist) }

    @Test func startsWithTheEyeOpeningFromTheGivenTime() {
        var flow = CalibrationFlow(startedAt: 5)
        #expect(flow.step == .opening)
        flow.update(reading(), at: 6.0)
        #expect(flow.step == .opening)
        flow.update(reading(), at: 6.2)
        #expect(flow.step == .finding)
    }

    @Test func theEyeOpensThenStartsLooking() {
        var flow = CalibrationFlow()
        flow.update(reading(), at: 1.0)
        #expect(flow.step == .opening)
        flow.update(reading(), at: 1.2)
        #expect(flow.step == .finding)
    }

    @Test func findingNeedsTheWholeBodyAndTheRightDistanceForAMoment() {
        var flow = CalibrationFlow()
        flow.update(reading(), at: 1.2)
        flow.update(reading(head: false), at: 1.3)
        flow.update(reading(inBand: false), at: 2.5)
        #expect(flow.step == .finding)
        flow.update(reading(), at: 3.0)
        flow.update(reading(), at: 3.5)
        #expect(flow.step == .finding)
        let cues = flow.update(reading(), at: 3.85)
        #expect(flow.step == .catching)
        #expect(cues == [.found])
        #expect(flow.brushes.count == 2)
    }

    @Test func brushesWaitAboveAndOutsideTheShoulders() {
        let homes = CalibrationFlow.homes(reading())
        #expect(homes[0].x < left.x)
        #expect(homes[1].x > right.x)
        #expect(homes[0].y < left.y)
        #expect(abs(homes[0].y - homes[1].y) < 0.0001)
    }

    @Test func aHandNearAHomeCatchesThatBrushOnly() {
        var flow = found()
        let home = flow.brushes[0].home
        let cues = flow.update(reading(hands: [hand(home + SIMD2(0.02, 0))]), at: 2.4)
        #expect(cues == [.caught])
        #expect(flow.brushes[0].isHeld)
        #expect(!flow.brushes[1].isHeld)
    }

    @Test func aHandFarFromEveryHomeCatchesNothing() {
        var flow = found()
        flow.update(reading(hands: [hand(SIMD2(0.5, 0.9))]), at: 2.4)
        #expect(flow.brushes.allSatisfy { !$0.isHeld })
    }

    @Test func oneHandCannotHoldBothBrushes() {
        var flow = found()
        let middle = (flow.brushes[0].home + flow.brushes[1].home) / 2
        var fake = reading(hands: [hand(middle)])
        fake.aspect = 0.1
        flow.update(fake, at: 2.4)
        #expect(flow.brushes.filter(\.isHeld).count <= 1)
    }

    @Test func aHeldBrushFollowsItsHand() {
        var flow = found()
        let home = flow.brushes[0].home
        flow.update(reading(hands: [hand(home)]), at: 2.4)
        flow.update(reading(hands: [hand(home + SIMD2(0.1, 0.05))]), at: 2.5)
        #expect(simd_distance(flow.brushes[0].position, home + SIMD2(0.1, 0.05)) < 0.0001)
    }

    @Test func aLostHandDropsItsBrushAfterAMoment() {
        var flow = found()
        flow.update(reading(hands: [hand(flow.brushes[0].home)]), at: 2.4)
        flow.update(reading(), at: 2.8)
        #expect(flow.brushes[0].isHeld)
        let cues = flow.update(reading(), at: 3.1)
        #expect(cues == [.dropped])
        #expect(!flow.brushes[0].isHeld)
        #expect(flow.brushes[0].position == flow.brushes[0].home)
    }

    @Test func bothBrushesCaughtAsksForASqueeze() {
        var flow = found()
        let homes = flow.brushes.map(\.home)
        flow.update(reading(hands: homes.map { hand($0) }), at: 2.4)
        #expect(flow.step == .squeezing)
    }

    @Test func squeezingBothBrushesStartsTheCountdown() {
        var flow = found()
        let homes = flow.brushes.map(\.home)
        flow.update(reading(hands: homes.map { hand($0) }), at: 2.4)
        flow.update(reading(hands: homes.map { hand($0, fist: true) }), at: 2.5)
        #expect(flow.step == .squeezing)
        let cues = flow.update(reading(hands: homes.map { hand($0, fist: true) }), at: 2.6)
        #expect(cues == [.squeezed, .squeezed, .tick])
        #expect(flow.step == .countdown(3))
    }

    @Test func withoutASqueezeItNeverCountsDown() {
        var flow = found()
        let homes = flow.brushes.map(\.home)
        flow.update(reading(hands: homes.map { hand($0) }), at: 2.4)
        flow.update(reading(hands: homes.map { hand($0) }), at: 60)
        #expect(flow.step == .squeezing)
    }

    @Test func squeezingOnlyOneBrushKeepsWaiting() {
        var flow = found()
        let homes = flow.brushes.map(\.home)
        flow.update(reading(hands: homes.map { hand($0) }), at: 2.4)
        let squeezeOne = [hand(homes[0], fist: true), hand(homes[1])]
        flow.update(reading(hands: squeezeOne), at: 2.5)
        flow.update(reading(hands: squeezeOne), at: 2.6)
        flow.update(reading(hands: squeezeOne), at: 30)
        #expect(flow.brushes[0].isSqueezed)
        #expect(flow.step == .squeezing)
    }

    @Test func theCountdownTicksThenFinishes() {
        var flow = found()
        let homes = flow.brushes.map(\.home)
        flow.update(reading(hands: homes.map { hand($0) }), at: 2.4)
        flow.update(reading(hands: homes.map { hand($0, fist: true) }), at: 2.5)
        flow.update(reading(hands: homes.map { hand($0, fist: true) }), at: 3.0)
        #expect(flow.step == .countdown(3))
        #expect(flow.update(reading(), at: 4.1) == [.tick])
        #expect(flow.step == .countdown(2))
        flow.update(reading(), at: 5.1)
        #expect(flow.step == .countdown(1))
        flow.update(reading(), at: 6.0)
        #expect(flow.step == .done)
    }
}
