//
//  CalibrationFlowTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 11/11/26.
//

import Foundation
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

    private func hand(_ p: SIMD2<Float>, fist: Bool = false) -> CalibrationHand { CalibrationHand(position: p, isFist: fist) }

    private func positions(_ flow: CalibrationFlow) -> [SIMD2<Float>] { flow.critters.map(\.position) }

    // Hands exactly where each animal is; one flag per animal says whether that hand is a fist.
    private func holding(_ flow: CalibrationFlow, _ fists: Bool...) -> CalibrationReading {
        reading(hands: zip(positions(flow), fists).map { hand($0, fist: $1) })
    }

    private func found() -> CalibrationFlow {
        var flow = CalibrationFlow()
        flow.update(reading(), at: 1.3)
        flow.update(reading(), at: 1.4)
        flow.update(reading(), at: 2.3)
        return flow
    }

    // Both animals caught at 2.4, so the buckets are out.
    private func caught() -> (flow: CalibrationFlow, time: TimeInterval) {
        var flow = found()
        flow.update(reading(hands: positions(flow).map { hand($0) }), at: 2.4)
        return (flow, 2.4)
    }

    // Both fists on until both buckets are full.
    private func filled() -> (flow: CalibrationFlow, time: TimeInterval) {
        var (flow, time) = caught()
        while flow.step == .filling && time < 20 {
            time += 0.1
            flow.update(holding(flow, true, true), at: time)
        }
        return (flow, time)
    }

    // Open hands for half a second after both buckets are full, so the countdown has just begun.
    private func released() -> (flow: CalibrationFlow, time: TimeInterval) {
        var (flow, time) = filled()
        time += 0.1
        flow.update(holding(flow, false, false), at: time)
        time += 0.5
        flow.update(holding(flow, false, false), at: time)
        return (flow, time)
    }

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
        #expect(flow.critters.isEmpty)
        flow.update(reading(), at: 3.0)
        flow.update(reading(), at: 3.5)
        #expect(flow.step == .finding)
        let cues = flow.update(reading(), at: 3.85)
        #expect(flow.step == .catching)
        #expect(cues == [.found])
        #expect(flow.critters.map(\.kind) == [.ladybug, .butterfly])
    }

    @Test func freeAnimalsWanderWhileCatching() {
        var flow = found()
        let before = positions(flow)
        for i in 1...50 { flow.update(reading(), at: 2.3 + Double(i) * 0.1) }
        #expect(positions(flow) != before)
        #expect(flow.critters.allSatisfy { !$0.isHeld })
        #expect(flow.step == .catching)
    }

    @Test func aHandNearAnAnimalCatchesThatAnimalOnly() {
        var flow = found()
        let cues = flow.update(reading(hands: [hand(flow.critters[0].position + SIMD2(0.02, 0))]), at: 2.4)
        #expect(cues == [.caught])
        #expect(flow.critters[0].isHeld)
        #expect(!flow.critters[1].isHeld)
        #expect(flow.step == .catching)
    }

    @Test func aHandFarFromBothCatchesNothing() {
        var flow = found()
        flow.update(reading(hands: [hand(SIMD2(0.5, 0.95))]), at: 2.4)
        #expect(flow.critters.allSatisfy { !$0.isHeld })
    }

    @Test func oneHandBetweenTwoAnimalsCatchesOnlyTheNearer() {
        var flow = found()
        let middle = (flow.critters[0].position + flow.critters[1].position) / 2
        var squeezed = reading(hands: [hand(middle)])
        squeezed.aspect = 0.1
        flow.update(squeezed, at: 2.4)
        #expect(flow.critters.filter(\.isHeld).count == 1)
    }

    @Test func theSameHandReportedTwiceStillHoldsOneAnimal() {
        var flow = found()
        let spot = flow.critters[0].position
        flow.update(reading(hands: [hand(spot), hand(spot)]), at: 2.4)
        #expect(flow.critters.filter(\.isHeld).count == 1)
    }

    @Test func aHeldAnimalFollowsItsHand() {
        var flow = found()
        let spot = flow.critters[0].position
        flow.update(reading(hands: [hand(spot)]), at: 2.4)
        flow.update(reading(hands: [hand(spot + SIMD2(0.1, 0.05))]), at: 2.5)
        #expect(simd_distance(flow.critters[0].position, spot + SIMD2(0.1, 0.05)) < 0.0001)
    }

    @Test func aLostHandDropsItsAnimalAfterSixTenthsAndItFliesAgain() {
        var flow = found()
        flow.update(reading(hands: [hand(flow.critters[0].position)]), at: 2.4)
        flow.update(reading(), at: 2.8)
        #expect(flow.critters[0].isHeld)
        let cues = flow.update(reading(), at: 3.1)
        #expect(cues == [.dropped])
        #expect(!flow.critters[0].isHeld)
        let spot = flow.critters[0].position
        flow.update(reading(), at: 3.2)
        #expect(flow.critters[0].position != spot)
        flow.update(reading(hands: [hand(flow.critters[0].position)]), at: 3.3)
        #expect(flow.critters[0].isHeld)
    }

    @Test func bothCaughtOpensTheBuckets() {
        var flow = found()
        let cues = flow.update(reading(hands: positions(flow).map { hand($0) }), at: 2.4)
        #expect(cues == [.caught, .caught])
        #expect(flow.step == .filling)
        #expect(flow.fills.allSatisfy { $0.level == 0 })
    }

    @Test func onlyAHeldFistPoursIntoItsOwnBucket() {
        var (flow, time) = caught()
        var cues: [CalibrationCue] = []
        for _ in 0..<3 {
            time += 0.1
            cues += flow.update(holding(flow, false, false), at: time)
        }
        #expect(flow.fills.allSatisfy { $0.level == 0 })
        for _ in 0..<4 {
            time += 0.1
            cues += flow.update(holding(flow, true, false), at: time)
        }
        #expect(cues.filter { $0 == .poured }.count == 1)
        #expect(flow.fills[0].level > 0.03 && flow.fills[0].level < 0.2)
        #expect(flow.fills[0].kind == .ladybug)
        #expect(flow.fills[1].level == 0)
    }

    @Test func eachAnimalPoursIntoTheBucketOnTheSideItWasCaught() {
        let (flow, _) = caught()
        #expect(flow.critters.map(\.bucket) == [0, 1])
    }

    @Test func aSecondAnimalCaughtOnTheSameSideTakesTheOtherBucket() {
        #expect(CalibrationFlow.bucket(forCatchAt: 0.3, taken: []) == 0)
        #expect(CalibrationFlow.bucket(forCatchAt: 0.7, taken: []) == 1)
        #expect(CalibrationFlow.bucket(forCatchAt: 0.3, taken: [0]) == 1)
        #expect(CalibrationFlow.bucket(forCatchAt: 0.7, taken: [1]) == 0)
        #expect(CalibrationFlow.bucket(forCatchAt: 0.3, taken: [1]) == 0)
    }

    @Test func aDroppedAnimalLosesItsBucketAndPicksOneAgain() {
        var flow = found()
        flow.update(reading(hands: [hand(flow.critters[1].position)]), at: 2.4)
        #expect(flow.critters[1].bucket == 1)
        flow.update(reading(), at: 3.1)
        #expect(flow.critters[1].bucket == nil)
        flow.update(reading(hands: [hand(flow.critters[1].position)]), at: 3.2)
        #expect(flow.critters[1].isHeld)
        #expect(flow.critters[1].bucket != nil)
    }

    @Test func twoFistsFillTheTwoBucketsTogetherInAboutThreeSeconds() {
        var (flow, time) = caught()
        var cues: [CalibrationCue] = []
        while flow.step == .filling && time < 20 {
            time += 0.1
            cues += flow.update(holding(flow, true, true), at: time)
        }
        #expect(flow.step == .releasing)
        #expect(cues.filter { $0 == .filled }.count == 1)
        #expect(flow.fills.allSatisfy { $0.isFull })
        #expect(time - 2.4 > 2.9 && time - 2.4 < 3.5)
    }

    @Test func oneFullBucketWaitsForTheOther() {
        var (flow, time) = caught()
        while !flow.fills[0].isFull && time < 20 {
            time += 0.1
            flow.update(holding(flow, true, false), at: time)
        }
        #expect(flow.fills[0].isFull)
        #expect(flow.fills[1].level == 0)
        #expect(flow.step == .filling)
    }

    @Test func anOpenHandPausesAndALostHandDoesNotDrain() {
        var (flow, time) = caught()
        for _ in 0..<10 {
            time += 0.1
            flow.update(holding(flow, true, true), at: time)
        }
        let level = flow.fills[0].level
        #expect(level > 0.1)
        for _ in 0..<10 {
            time += 0.1
            flow.update(holding(flow, false, false), at: time)
        }
        #expect(flow.fills[0].level == level)
        for _ in 0..<10 {
            time += 0.1
            flow.update(reading(), at: time)
        }
        #expect(flow.fills[0].level == level)
        #expect(flow.step == .filling)
    }

    @Test func aDroppedAnimalCanBeCaughtAgainWhileFilling() {
        var (flow, time) = caught()
        for _ in 0..<8 {
            time += 0.1
            flow.update(reading(), at: time)
        }
        #expect(flow.critters.allSatisfy { !$0.isHeld })
        #expect(flow.step == .filling)
        time += 0.1
        flow.update(reading(hands: [hand(flow.critters[1].position)]), at: time)
        #expect(flow.critters[1].isHeld)
        #expect(flow.step == .filling)
    }

    @Test func leavingTheRightDistanceDoesNotChangeTheStep() {
        var (flow, time) = caught()
        time += 0.1
        var away = holding(flow, true, true)
        away.inBand = false
        flow.update(away, at: time)
        #expect(flow.step == .filling)
    }

    @Test func releasingWaitsWhileAFistIsHeld() {
        var (flow, time) = filled()
        #expect(flow.step == .releasing)
        for _ in 0..<20 {
            time += 0.1
            flow.update(holding(flow, true, false), at: time)
        }
        #expect(flow.step == .releasing)
    }

    @Test func openHandsForFourTenthsReleaseAndCountDown() {
        var (flow, time) = filled()
        time += 0.1
        #expect(flow.update(holding(flow, false, false), at: time).isEmpty)
        time += 0.2
        flow.update(holding(flow, false, false), at: time)
        #expect(flow.step == .releasing)
        time += 0.25
        let cues = flow.update(holding(flow, false, false), at: time)
        #expect(cues == [.released, .tick])
        #expect(flow.step == .countdown(3))
    }

    @Test func aFistInTheMiddleOfTheOpenHoldStartsItAgain() {
        var (flow, time) = filled()
        time += 0.1
        flow.update(holding(flow, false, false), at: time)
        time += 0.3
        flow.update(holding(flow, true, false), at: time)
        time += 0.3
        flow.update(holding(flow, false, false), at: time)
        #expect(flow.step == .releasing)
    }

    @Test func bothAnimalsDroppedAlsoReleases() {
        var (flow, time) = filled()
        for _ in 0..<12 {
            time += 0.1
            flow.update(reading(), at: time)
        }
        #expect(flow.step == .countdown(3))
    }

    @Test func theCountdownTicksThenFinishes() {
        var (flow, time) = released()
        #expect(flow.step == .countdown(3))
        #expect(flow.update(reading(), at: time + 1.1) == [.tick])
        #expect(flow.step == .countdown(2))
        flow.update(reading(), at: time + 2.1)
        #expect(flow.step == .countdown(1))
        flow.update(reading(), at: time + 3.05)
        #expect(flow.step == .done)
    }
}
