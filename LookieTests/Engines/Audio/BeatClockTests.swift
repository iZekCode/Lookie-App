//
//  BeatClockTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Testing
@testable import Lookie

struct BeatClockTests {
    private static let rate: Float = 48_000

    private func steps(frames: Int, clock: inout BeatClock) -> [(offset: Int, step: Int, bar: Int)] {
        var found: [(offset: Int, step: Int, bar: Int)] = []
        clock.advance(frames: frames) { found.append(($0, $1, $2)) }
        return found
    }

    @Test func firstDownbeatComesRightAway() {
        var clock = BeatClock(sampleRate: Self.rate)
        let found = steps(frames: 100, clock: &clock)
        #expect(found.count == 1)
        #expect(found.first?.offset == 0 && found.first?.step == 0 && found.first?.bar == 0)
    }

    @Test func stepsFollowEachOtherAtTheTempo() {
        var clock = BeatClock(sampleRate: Self.rate)
        let found = steps(frames: Int(Self.rate * 60 / Float(BeatClock.bpm)), clock: &clock)
        // One beat holds four sixteenths.
        #expect(found.count == 4 || found.count == 5)
        #expect(found.map(\.step) == Array(0..<found.count))
    }

    @Test func barsRollOverAfterSixteenSteps() {
        var clock = BeatClock(sampleRate: Self.rate)
        let found = steps(frames: Int(Self.rate * 4 * 60 / Float(BeatClock.bpm)) + 10, clock: &clock)
        #expect(found.first { $0.bar == 1 }?.step == 0)
        #expect(clock.bar == 1)
    }

    @Test func splittingTheBlocksChangesNothing() {
        var whole = BeatClock(sampleRate: Self.rate)
        var parts = BeatClock(sampleRate: Self.rate)
        let all = steps(frames: 48_000, clock: &whole)
        var pieces: [(offset: Int, step: Int, bar: Int)] = []
        for block in 0..<100 {
            pieces += steps(frames: 480, clock: &parts).map { ($0.offset + block * 480, $0.step, $0.bar) }
        }
        #expect(all.map(\.offset) == pieces.map(\.offset))
        #expect(all.map(\.step) == pieces.map(\.step))
        #expect(whole.beat == parts.beat)
    }

    @Test func beatStartsAtZeroAndCountsQuarterNotes() {
        var clock = BeatClock(sampleRate: Self.rate)
        #expect(clock.beat == 0)
        _ = steps(frames: Int(Self.rate * 2), clock: &clock)
        #expect(abs(clock.beat - 2 * BeatClock.bpm / 60) < 0.1)
    }
}
