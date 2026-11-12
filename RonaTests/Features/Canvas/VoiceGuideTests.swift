//
//  VoiceGuideTests.swift
//  RonaTests
//
//  Created by Filbert Naldo Wijaya on 12/11/26.
//

import Testing
import simd
@testable import Rona

struct VoiceGuideTests {
    private let dt: Float = 1.0 / 30
    private let line = [[SIMD2<Float>(-2, 0), SIMD2(2, 0)]]

    private func guide(_ lines: [[SIMD2<Float>]]) throws -> VoiceGuide {
        try #require(VoiceGuide(lines: lines))
    }

    private func hand(_ slot: Int, _ x: Float, _ y: Float) -> GuideHandInput {
        GuideHandInput(slot: slot, position: SIMD2(x, y), tracking: true)
    }

    // Runs the guide for some seconds and collects what it says; `hands(t)` gives the hands at each moment.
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

    // MARK: Starting

    @Test func saysHelloOnceTheHandsAreThere() throws {
        var guide = try guide(line)
        let cues = run(&guide, seconds: 3) { _ in [hand(0, 0, 2)] }
        #expect(cues.first?.clip == .start)
        #expect(cues.filter { $0.clip == .start }.count == 1)
    }

    @Test func staysQuietWhileAClipIsStillPlaying() throws {
        var guide = try guide(line)
        #expect(run(&guide, seconds: 20, speaking: true) { _ in [hand(0, 0, 2)] }.isEmpty)
    }

    // MARK: Reading the hand

    @Test func aHandAboveTheLineIsToldToGoDown() throws {
        var guide = try guide(line)
        let cues = moves(run(&guide, seconds: 12) { _ in [hand(0, 0, 2)] })
        #expect(cues.first?.clip == .move(.south, little: false, again: false))
    }

    @Test func aHandJustAboveTheLineIsToldAnEasyLittleStep() throws {
        var guide = try guide(line)
        let cues = moves(run(&guide, seconds: 12) { _ in [hand(0, 0.8, 0)] })
        #expect(cues.first?.clip == .move(.west, little: true, again: false) || cues.first?.clip == .move(.northWest, little: true, again: false)
                || cues.first?.clip == .move(.southWest, little: true, again: false) || cues.first?.clip == .move(.south, little: true, again: false)
                || cues.first?.clip == .move(.east, little: true, again: false))
    }

    @Test func aHandBelowAndToTheLeftIsSentUpAndRight() throws {
        var guide = try guide(line)
        let cues = moves(run(&guide, seconds: 12) { _ in [hand(0, -3.5, -1.5)] })
        guard case .move(let direction, _, _)? = cues.first?.clip else {
            Issue.record("no direction given")
            return
        }
        #expect(direction == .northEast)
    }

    @Test func aHandOnTheLineIsToldWhichWayItRuns() throws {
        var guide = try guide(line)
        let cues = moves(run(&guide, seconds: 14) { _ in [hand(0, -2, 0)] })
        guard case .move(let direction, _, _)? = cues.first?.clip else {
            Issue.record("no direction given")
            return
        }
        #expect(direction == .east)
    }

    @Test func theSameWayTwiceSoundsLikeKeepGoing() throws {
        var guide = try guide(line)
        let cues = moves(run(&guide, seconds: 30) { _ in [hand(0, 0, 2)] })
        #expect(cues.count >= 2)
        #expect(cues.first?.clip == .move(.south, little: false, again: false))
        #expect(cues.dropFirst().first?.clip == .move(.south, little: false, again: true))
    }

    // MARK: Following without nagging

    @Test func aHandFollowingTheLineSteadilyHearsNoDirections() throws {
        var guide = try guide(line)
        let cues = run(&guide, seconds: 9) { t in [hand(0, -2 + t * 0.4, 0)] }
        #expect(moves(cues).isEmpty)
    }

    @Test func aTrembleDoesNotCountAsMovingTowardTheLine() throws {
        var still = try guide(line)
        var shaky = try guide(line)
        let stillCues = moves(run(&still, seconds: 8) { _ in [hand(0, 0, 2)] })
        let shakyCues = moves(run(&shaky, seconds: 8) { t in [hand(0, 0.05 * sin(t * 40), 2 + 0.05 * cos(t * 37))] })
        #expect(!stillCues.isEmpty)
        #expect(shakyCues.count == stillCues.count)
    }

    @Test func aBendIsAnnouncedBeforeTheHandGetsThere() throws {
        var guide = try guide([[SIMD2(-3, 0), SIMD2(0, 0), SIMD2(0, 2)]])
        let cues = run(&guide, seconds: 12) { t in [hand(0, -3 + t * 0.35, 0)] }
        let heardUp = moves(cues).contains { if case .move(let d, _, _) = $0.clip { d.group == .up } else { false } }
        #expect(heardUp)
    }

    @Test func progressIsPraisedButNotEveryStep() throws {
        var guide = try guide(line)
        let cues = run(&guide, seconds: 7) { t in [hand(0, -2 + t * 0.55, 0)] }
        let praise = cues.filter { if case .praise = $0.clip { true } else { false } }
        #expect(!praise.isEmpty)
        #expect(praise.count <= 2)
    }

    @Test func tracingTheWholeLineEndsWithACheer() throws {
        var guide = try guide(line)
        let cues = run(&guide, seconds: 14) { t in [hand(0, -2 + min(t * 0.4, 4), 0)] }
        #expect(cues.last?.clip == .finished)
        #expect(guide.isFinished)
        #expect(guide.progress >= 0.95)
        let after = run(&guide, seconds: 20) { _ in [hand(0, 2, 0)] }
        #expect(after.isEmpty)
    }

    @Test func aWideSweepOfASlowChildStillCounts() throws {
        var guide = try guide(line)
        _ = run(&guide, seconds: 14) { t in [hand(0, -2 + min(t * 0.4, 4), 0.4)] }
        #expect(guide.progress >= 0.95)
    }

    // MARK: Two hands

    @Test func bothHandsPaintOverTheOutline() throws {
        var guide = try guide(line)
        _ = run(&guide, seconds: 6) { t in [hand(0, -2 + t * 0.35, 0), hand(1, 2 - t * 0.35, 0)] }
        #expect(guide.progress > 0.7)
    }

    @Test func theBusierHandGetsTheTalkingAndItsSide() throws {
        var guide = try guide(line)
        let right = run(&guide, seconds: 14) { t in [hand(0, -3, 3), hand(1, 3 + 0.8 * sin(t * 3), 3)] }
        let spoken = moves(right)
        #expect(!spoken.isEmpty)
        #expect(spoken.allSatisfy { $0.pan == 0.8 })
        #expect(guide.leadSlot == 1)

        var other = try self.guide(line)
        let left = run(&other, seconds: 14) { t in [hand(0, -3 + 0.8 * sin(t * 3), 3), hand(1, 3, 3)] }
        #expect(moves(left).allSatisfy { $0.pan == -0.8 })
        #expect(other.leadSlot == 0)
    }

    @Test func theTalkingMovesToTheOtherHandWhenThatOneTakesOver() throws {
        var guide = try guide(line)
        _ = run(&guide, seconds: 6) { t in [hand(0, -3 + 0.8 * sin(t * 3), 3), hand(1, 3, 3)] }
        #expect(guide.leadSlot == 0)
        _ = run(&guide, seconds: 6) { t in [hand(0, -3, 3), hand(1, 3 + 0.8 * sin(t * 3), 3)] }
        #expect(guide.leadSlot == 1)
    }

    @Test func oneHandAloneGetsNoSidePan() throws {
        var guide = try guide(line)
        let cues = run(&guide, seconds: 12) { _ in [hand(1, 3, 3)] }
        #expect(!moves(cues).isEmpty)
        #expect(cues.allSatisfy { $0.pan == 0 })
    }

    @Test func theOtherHandKeepsTheVoiceGoingWhenOneIsLost() throws {
        var guide = try guide(line)
        _ = run(&guide, seconds: 6) { t in [hand(0, -3 + 0.8 * sin(t * 3), 3), hand(1, 3, 3)] }
        let cues = run(&guide, seconds: 14) { _ in [hand(1, 3, 3)] }
        #expect(guide.leadSlot == 1)
        #expect(!moves(cues).isEmpty)
    }

    // MARK: Losing the hands

    @Test func nothingIsSaidWhileNoHandIsSeen() throws {
        var guide = try guide(line)
        #expect(run(&guide, seconds: 30) { _ in [] }.isEmpty)
        let hidden = run(&guide, seconds: 30) { _ in [GuideHandInput(slot: 0, position: SIMD2(0, 2), tracking: false)] }
        #expect(hidden.isEmpty)
    }

    @Test func theVoiceWaitsABreathWhenAHandComesBack() throws {
        var guide = try guide(line)
        _ = run(&guide, seconds: 4) { _ in [hand(0, 0, 2)] }
        _ = run(&guide, seconds: 6) { _ in [] }
        var first: Float?
        var t: Float = 0
        while t < 6, first == nil {
            if guide.update(dt: dt, hands: [hand(0, 0, 2)], speaking: false) != nil { first = t }
            t += dt
        }
        #expect((first ?? 0) >= GuidePacing.settle - 0.1)
    }

    @Test func whatWasTracedIsRememberedAcrossALostHand() throws {
        var guide = try guide(line)
        _ = run(&guide, seconds: 4) { t in [hand(0, -2 + t * 0.5, 0)] }
        let before = guide.progress
        _ = run(&guide, seconds: 10) { _ in [] }
        #expect(guide.progress == before)
        #expect(before > 0.3)
    }

    // MARK: Adapting

    @Test func aSlowChildGetsLongerPauses() throws {
        var quick = try guide(line)
        var slow = try guide(line)
        let quickCues = moves(run(&quick, seconds: 60) { t in [hand(0, 2 * sin(t * 2), 3)] })
        let slowCues = moves(run(&slow, seconds: 60) { t in [hand(0, 0.5 * sin(t * 0.7), 3)] })
        #expect(quickCues.count > slowCues.count)
    }

    @Test func aChildWhoStraysGetsAWiderPath() {
        #expect(GuidePacing.tolerance(strayRatio: 0.9) > GuidePacing.tolerance(strayRatio: 0.1))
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
                return [hand(0, points[Int(index)].x, points[Int(index)].y)]
            }
            #expect(guide.progress >= 0.95, "\(design.id) stops at \(guide.progress)")
        }
    }
}
