//
//  VoiceGuideTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 12/11/26.
//

import Testing
import simd
@testable import Lookie

struct VoiceGuideTests {
    private let dt: Float = 1.0 / 30
    private let line = [[SIMD2<Float>(-2, 0), SIMD2(2, 0)]]

    private func guide(_ lines: [[SIMD2<Float>]]) throws -> VoiceGuide {
        try #require(VoiceGuide(lines: lines))
    }

    private func hand(_ slot: Int, _ x: Float, _ y: Float, painting: Bool = true) -> GuideHandInput {
        GuideHandInput(slot: slot, position: SIMD2(x, y), tracking: true, painting: painting)
    }

    private func run(_ guide: inout VoiceGuide, seconds: Float, speaking: Bool = false,
                     hands: (Float) -> [GuideHandInput]) -> [GuideCue] {
        var cues: [GuideCue] = []
        var t: Float = 0
        while t < seconds {
            if let cue = guide.update(dt: dt, hands: hands(t), speaking: speaking) { cues.append(cue) }
            t += dt
        }
        return cues
    }

    private func moves(_ cues: [GuideCue]) -> [GuideCue] {
        cues.filter { if case .move = $0.clip { true } else { false } }
    }

    private func count(_ clip: GuideClip, in cues: [GuideCue]) -> Int {
        cues.filter { $0.clip == clip }.count
    }

    // MARK: Telling the child what to do

    @Test func theFirstThingSaidIsWhatToDo() throws {
        var guide = try guide(line)
        let cues = run(&guide, seconds: 3) { _ in [] }
        #expect(cues.first?.clip == .goal)
        #expect(count(.goal, in: cues) == 1)
    }

    @Test func aChildWithNoHandUpIsAskedToLiftOneAndNotNagged() throws {
        var guide = try guide(line)
        let cues = run(&guide, seconds: 30) { _ in [] }
        #expect(cues.dropFirst().first?.clip == .raiseHand(.right))
        #expect(cues.count <= 5)
        #expect(cues.dropFirst().allSatisfy { $0.clip == .raiseHand(.right) })
    }

    @Test func aRaisedHandFarFromTheStartIsToldToAimThere() throws {
        var guide = try guide(line)
        let cues = run(&guide, seconds: 12) { _ in [hand(1, 2, 3, painting: false)] }
        #expect(count(.aimAtStart, in: cues) >= 1)
        #expect(moves(cues).isEmpty)
    }

    @Test func anOpenHandAtTheStartIsToldToMakeAFist() throws {
        var guide = try guide(line)
        let cues = run(&guide, seconds: 12) { _ in [hand(1, -2, 0, painting: false)] }
        #expect(count(.makeFist, in: cues) >= 1)
        #expect(count(.aimAtStart, in: cues) == 0)
        #expect(guide.progress == 0)
    }

    @Test func aHandOnTheLineLosesNothingToSayWhenItIsOpenBecauseItIsToldToClose() throws {
        var guide = try guide(line)
        _ = run(&guide, seconds: 5) { t in [hand(1, -2 + t * 0.4, 0)] }
        let before = guide.progress
        let cues = run(&guide, seconds: 14) { _ in [hand(1, 0.7, 0, painting: false)] }
        #expect(guide.progress == before)
        #expect(count(.makeFist, in: cues) >= 1)
        let later = run(&guide, seconds: 20) { _ in [hand(1, 0.7, 0, painting: false)] }
        #expect(count(.praise, in: later) == 0)
    }

    // MARK: Cheering only for real progress

    @Test func nothingIsCheeredWhileTheHandOnlyHoversOverTheLine() throws {
        var guide = try guide(line)
        let cues = run(&guide, seconds: 14) { t in [hand(1, -2 + min(t * 0.4, 4), 0, painting: false)] }
        #expect(guide.progress == 0)
        for clip in [GuideClip.praise, .partDone, .almostDone, .finished] { #expect(count(clip, in: cues) == 0) }
    }

    @Test func tracingTheLineWithAFistIsPraisedButNotEveryStep() throws {
        var guide = try guide(line)
        let cues = run(&guide, seconds: 7) { t in [hand(1, -2 + t * 0.55, 0)] }
        let praise = count(.praise, in: cues)
        #expect(praise >= 1)
        #expect(praise <= 2)
    }

    @Test func praiseForProgressThatAlreadyStoppedIsLeftOut() throws {
        var guide = try guide(line)
        let cues = run(&guide, seconds: 14) { t in
            t < 2 ? [hand(1, -2 + t * 0.4, 0)] : [hand(1, 3, 3, painting: false)]
        }
        #expect(guide.progress > 0)
        #expect(count(.praise, in: cues) == 0)
    }

    @Test func finishingAPartIsCheeredAndTheNextOneIsNamed() throws {
        var guide = try guide([[SIMD2(-2, 1), SIMD2(0, 1)], [SIMD2(-2, -1), SIMD2(2, -1)]])
        let cues = run(&guide, seconds: 12) { t in [hand(1, -2 + min(t * 0.4, 2), 1)] }
        let cheer = try #require(cues.first { $0.clip == .partDone })
        #expect(cheer.clips == [.partDone, .nextPart])
        #expect(!guide.isFinished)
    }

    @Test func nearTheEndTheChildIsToldItIsAlmostDoneBeforeTheFinalCheer() throws {
        var guide = try guide(line)
        let cues = run(&guide, seconds: 20) { t in [hand(1, -2 + min(t * 0.3, 4), 0)] }
        let almost = try #require(cues.firstIndex { $0.clip == .almostDone })
        let finished = try #require(cues.firstIndex { $0.clip == .finished })
        #expect(almost < finished)
        #expect(cues[finished].clips == [.finished])
        #expect(cues.last == cues[finished])
        #expect(guide.isFinished)
        #expect(guide.progress >= 0.95)
        #expect(run(&guide, seconds: 20) { _ in [hand(1, 2, 0)] }.isEmpty)
    }

    @Test func aWideSweepOfASlowChildStillCounts() throws {
        var guide = try guide(line)
        _ = run(&guide, seconds: 14) { t in [hand(1, -2 + min(t * 0.4, 4), 0.4)] }
        #expect(guide.progress >= 0.95)
    }

    // MARK: Steering

    @Test func aPaintingHandAboveTheLineIsToldToGoDown() throws {
        var guide = try guide(line)
        let cues = moves(run(&guide, seconds: 12) { _ in [hand(1, 0, 2)] })
        #expect(cues.first?.clip == .move(.south, little: false, again: false))
    }

    @Test func aPaintingHandBelowAndToTheLeftIsSentUpAndRight() throws {
        var guide = try guide(line)
        let cues = moves(run(&guide, seconds: 12) { _ in [hand(1, -3.5, -1.5)] })
        guard case .move(let direction, _, _)? = cues.first?.clip else {
            Issue.record("no direction given")
            return
        }
        #expect(direction == .northEast)
    }

    @Test func aPaintingHandJustOffTheLineIsToldAnEasyLittleStep() throws {
        var guide = try guide(line)
        let cues = moves(run(&guide, seconds: 12) { _ in [hand(1, 0, 0.8)] })
        guard case .move(_, let little, _)? = cues.first?.clip else {
            Issue.record("no direction given")
            return
        }
        #expect(little)
    }

    @Test func theSameWayTwiceSoundsLikeKeepGoing() throws {
        var guide = try guide(line)
        let cues = moves(run(&guide, seconds: 30) { _ in [hand(1, 0, 2)] })
        #expect(cues.count >= 2)
        #expect(cues.first?.clip == .move(.south, little: false, again: false))
        #expect(cues.dropFirst().first?.clip == .move(.south, little: false, again: true))
    }

    @Test func aTrembleDoesNotCountAsMovingTowardTheLine() throws {
        var still = try guide(line)
        var shaky = try guide(line)
        let stillCues = moves(run(&still, seconds: 8) { _ in [hand(1, 0, 2)] })
        let shakyCues = moves(run(&shaky, seconds: 8) { t in [hand(1, 0.05 * sin(t * 40), 2 + 0.05 * cos(t * 37))] })
        #expect(!stillCues.isEmpty)
        #expect(shakyCues.count == stillCues.count)
    }

    @Test func aBendIsAnnouncedBeforeTheHandGetsThere() throws {
        var guide = try guide([[SIMD2(-3, 0), SIMD2(0, 0), SIMD2(0, 2)]])
        let cues = run(&guide, seconds: 12) { t in [hand(1, -3 + t * 0.35, 0)] }
        let heardUp = moves(cues).contains { if case .move(let d, _, _) = $0.clip { d.group == .up } else { false } }
        #expect(heardUp)
    }

    @Test func aHandFollowingTheLineSteadilyHearsNoDirections() throws {
        var guide = try guide(line)
        let cues = run(&guide, seconds: 9) { t in [hand(1, -2 + t * 0.4, 0)] }
        #expect(moves(cues).isEmpty)
    }

    // MARK: Naming the hand

    @Test func theHandIsNamedFirstThenOnlyNowAndThen() throws {
        var guide = try guide(line)
        let cues = moves(run(&guide, seconds: 40) { _ in [hand(1, 0, 2)] })
        #expect(cues.count >= 4)
        #expect(cues[0].clips.first == .hand(.right))
        #expect(cues[1].namedSide == nil)
        #expect(cues.dropFirst(2).contains { $0.namedSide == .right })
    }

    @Test func theLeftHandIsCalledLeft() throws {
        var guide = try guide(line)
        let cues = moves(run(&guide, seconds: 12) { _ in [hand(0, 0, 2)] })
        #expect(cues.first?.namedSide == .left)
    }

    @Test func theHandNameIsSaidAgainWhenTheTalkingMovesToTheOtherHand() throws {
        var guide = try guide(line)
        _ = run(&guide, seconds: 3) { t in [hand(0, -2 + t * 0.4, 0)] }
        let cues = moves(run(&guide, seconds: 18) { _ in [hand(1, 3, 3)] })
        #expect(cues.first?.namedSide == .right)
    }

    // MARK: Two hands

    @Test func bothHandsPaintOverTheOutline() throws {
        var guide = try guide(line)
        _ = run(&guide, seconds: 6) { t in [hand(0, -2 + t * 0.35, 0), hand(1, 2 - t * 0.35, 0)] }
        #expect(guide.progress > 0.7)
    }

    @Test func theHandThatPaintsFirstKeepsTheTalking() throws {
        var guide = try guide(line)
        _ = run(&guide, seconds: 6) { t in [hand(0, -3, 3), hand(1, -2 + t * 0.4, 0)] }
        #expect(guide.leadSlot == 1)
        _ = run(&guide, seconds: 6) { t in [hand(0, -3 + 0.8 * sin(t * 3), 3), hand(1, 0.6, 0.6)] }
        #expect(guide.leadSlot == 1)
    }

    @Test func theTalkingIsPannedToTheSideOfItsHand() throws {
        var guide = try guide(line)
        let right = moves(run(&guide, seconds: 14) { _ in [hand(0, -3, 3), hand(1, 3, 3)] })
        #expect(!right.isEmpty)
        #expect(right.allSatisfy { abs($0.pan) == 0.8 })
    }

    @Test func oneHandAloneGetsNoSidePan() throws {
        var guide = try guide(line)
        let cues = run(&guide, seconds: 12) { _ in [hand(1, 3, 3)] }
        #expect(!moves(cues).isEmpty)
        #expect(cues.allSatisfy { $0.pan == 0 })
    }

    @Test func theOtherHandTakesOverWhenTheTalkedToHandStaysGone() throws {
        var guide = try guide(line)
        _ = run(&guide, seconds: 3) { t in [hand(0, -2 + t * 0.4, 0), hand(1, 3, 3)] }
        #expect(guide.leadSlot == 0)
        let cues = run(&guide, seconds: 14) { _ in [hand(1, 3, 3)] }
        #expect(guide.leadSlot == 1)
        #expect(!moves(cues).isEmpty)
    }

    // MARK: Losing the hands

    @Test func nothingButAnInviteIsSaidWhileNoHandIsSeen() throws {
        var guide = try guide(line)
        let cues = run(&guide, seconds: 30) { _ in [GuideHandInput(slot: 0, position: SIMD2(0, 2), tracking: false, painting: true)] }
        let invitesOnly = cues.allSatisfy { cue in
            if case .raiseHand = cue.clip { return true }
            return cue.clip == .goal
        }
        #expect(invitesOnly)
    }

    @Test func staysQuietWhileAClipIsStillPlaying() throws {
        var guide = try guide(line)
        #expect(run(&guide, seconds: 20, speaking: true) { _ in [hand(1, 0, 2)] }.isEmpty)
    }

    @Test func theVoiceWaitsABreathWhenAHandComesBack() throws {
        var guide = try guide(line)
        _ = run(&guide, seconds: 4) { _ in [hand(1, 0, 2)] }
        _ = run(&guide, seconds: 6) { _ in [] }
        var first: Float?
        var t: Float = 0
        while t < 6, first == nil {
            if guide.update(dt: dt, hands: [hand(1, 0, 2)], speaking: false) != nil { first = t }
            t += dt
        }
        #expect((first ?? 0) >= GuidePacing.settle - 0.1)
    }

    @Test func whatWasPaintedIsRememberedAcrossALostHand() throws {
        var guide = try guide(line)
        _ = run(&guide, seconds: 4) { t in [hand(1, -2 + t * 0.5, 0)] }
        let before = guide.progress
        _ = run(&guide, seconds: 10) { _ in [] }
        #expect(guide.progress == before)
        #expect(before > 0.3)
    }

    // MARK: Adapting

    @Test func aSlowChildGetsLongerPauses() throws {
        var quick = try guide(line)
        var slow = try guide(line)
        let quickCues = moves(run(&quick, seconds: 60) { t in [hand(1, 2 * sin(t * 2), 3)] })
        let slowCues = moves(run(&slow, seconds: 60) { t in [hand(1, 0.5 * sin(t * 0.7), 3)] })
        #expect(quickCues.count > slowCues.count)
    }

    @Test func aChildWhoStraysGetsAWiderPathButNotAHugeOne() {
        #expect(GuidePacing.tolerance(strayRatio: 0.9) > GuidePacing.tolerance(strayRatio: 0.1))
        #expect(GuidePacing.tolerance(strayRatio: 5) <= 1.4)
        #expect(GuidePacing.patience(movingSpeed: 0.2) > GuidePacing.patience(movingSpeed: 1.5))
    }

    // MARK: Every template

    @Test func everyTemplateCanBeFollowedFromEndToEnd() throws {
        for design in TemplateCatalog.all {
            let shape = design.art.shape(center: SIMD2(0, 0.25), size: SIMD2(6.4, 4.0) * SIMD2(0.72, 0.68) * design.art.spread)
            var guide = try #require(VoiceGuide(lines: shape.lines), "\(design.id) has no route")
            var points: [SIMD2<Float>] = []
            for part in guide.route.parts { points += part.map { guide.route.samples[$0] } }
            var index: Float = 0
            _ = run(&guide, seconds: Float(points.count) / 24 + 3) { _ in
                index = min(index + 0.8, Float(points.count - 1))
                return [hand(1, points[Int(index)].x, points[Int(index)].y)]
            }
            #expect(guide.progress >= 0.95, "\(design.id) stops at \(guide.progress)")
        }
    }

    @Test func theGuideGoesOnFromWhatWasTraced() throws {
        let line: [SIMD2<Float>] = [SIMD2(0, 0), SIMD2(3, 0)]
        var guide = try #require(VoiceGuide(lines: [line]))
        for k in 0..<60 {
            let hand = GuideHandInput(slot: 0, position: SIMD2(Float(k) / 40, 0), tracking: true, painting: true)
            _ = guide.update(dt: 0.1, hands: [hand], speaking: false)
        }
        #expect(guide.progress > 0.2)
        var again = try #require(VoiceGuide(lines: [line]))
        again.restore(guide.memory)
        #expect(again.progress == guide.progress)
        #expect(again.covered == guide.covered)
        #expect(again.memory == guide.memory)
    }

    @Test func aMemoryOfAnotherPictureIsLeftOut() throws {
        let long = try #require(VoiceGuide(lines: [[SIMD2(0, 0), SIMD2(5, 0)]]))
        var memory = long.memory
        memory.covered = memory.covered.map { _ in true }
        var short = try #require(VoiceGuide(lines: [[SIMD2(0, 0), SIMD2(2, 0)]]))
        short.restore(memory)
        #expect(short.progress == 0)
    }
}
