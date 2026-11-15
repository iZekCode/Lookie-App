//
//  GuideHandTrackTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 12/11/26.
//

import Testing
import simd
@testable import Lookie

struct GuideHandTrackTests {
    private let dt: Float = 1.0 / 30

    private func input(_ x: Float, _ y: Float, tracking: Bool = true) -> GuideHandInput {
        GuideHandInput(slot: 0, position: SIMD2(x, y), tracking: tracking, painting: true)
    }

    @Test func aNewHandAppearsWhereItIsWithoutRushingIn() {
        var track = GuideHandTrack(slot: 0)
        track.observe(input(2, 1), dt: dt)
        #expect(track.isTracking)
        #expect(track.position == SIMD2(2, 1))
        #expect(track.activity == 0)
    }

    @Test func aHandMovingSteadilyReadsAsFast() {
        var track = GuideHandTrack(slot: 0)
        for k in 0..<60 { track.observe(input(Float(k) * dt * 2, 0), dt: dt) }
        #expect(track.activity > 1.4 && track.activity < 2.2)
        #expect(track.velocity.x > 0)
    }

    @Test func aTrembleBarelyShowsAsTravelling() {
        var steady = GuideHandTrack(slot: 0)
        var shaky = GuideHandTrack(slot: 0)
        for k in 0..<60 {
            steady.observe(input(Float(k) * dt * 0.5, 0), dt: dt)
            shaky.observe(input(Float(k) * dt * 0.5, k % 2 == 0 ? 0.04 : -0.04), dt: dt)
        }
        #expect(shaky.activity < steady.activity * 2)
    }

    @Test func aMissingHandCountsHowLongItHasBeenGone() {
        var track = GuideHandTrack(slot: 0)
        track.observe(input(0, 0), dt: dt)
        for _ in 0..<30 { track.observe(nil, dt: dt) }
        #expect(!track.isTracking)
        #expect(abs(track.lostFor - 1) < 0.01)
        track.observe(input(3, 3), dt: dt)
        #expect(track.isTracking)
        #expect(track.lostFor == 0)
        #expect(track.position == SIMD2(3, 3))
    }

    @Test func aHandTheCameraDoesNotTrustIsTreatedAsMissing() {
        var track = GuideHandTrack(slot: 0)
        track.observe(input(0, 0, tracking: false), dt: dt)
        #expect(!track.isTracking)
    }
}
