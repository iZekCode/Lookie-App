//
//  ElasticSoundTests.swift
//  LookieTests
//
//  Created by Rizki Laeli on 17/11/26.
//

import Testing
@testable import Lookie

struct ElasticSoundTests {
    private func pull(_ sounder: inout ElasticSounder, from start: Float, step: Float, frames: Int) -> [SfxEvent] {
        var events: [SfxEvent] = []
        for k in 1...frames {
            events += sounder.update(pulling: true, stretch: start + step * Float(k), pan: 0, dt: 1.0 / 60)
        }
        return events
    }

    @Test func aStillPullMakesNoNotes() {
        var sounder = ElasticSounder()
        _ = pull(&sounder, from: 0, step: 0.05, frames: 5)
        #expect(pull(&sounder, from: 0.25, step: 0, frames: 60).isEmpty)
    }

    @Test func aFasterPullIsLouder() {
        var slow = ElasticSounder()
        var fast = ElasticSounder()
        let slowLevel = abs(pull(&slow, from: 0, step: 0.02, frames: 120).last?.c ?? 0)
        let fastLevel = abs(pull(&fast, from: 0, step: 0.06, frames: 60).last?.c ?? 0)
        #expect(fastLevel > slowLevel)
    }

    @Test func aFurtherPullPlaysHigherNotes() {
        var sounder = ElasticSounder()
        let events = pull(&sounder, from: 0, step: 0.06, frames: 60)
        #expect(events.count > 1)
        #expect(events.first!.a < events.last!.a)
        #expect(events.allSatisfy { $0.kind == .stretch && $0.c > 0 })
    }

    @Test func notesAreSparse() {
        var sounder = ElasticSounder()
        let events = pull(&sounder, from: 0, step: 0.06, frames: 60)
        #expect(events.count <= Int(ElasticSounder.steps))
    }

    @Test func easingBackPlaysFallingNotes() {
        var sounder = ElasticSounder()
        _ = pull(&sounder, from: 0, step: 0.06, frames: 30)
        var events: [SfxEvent] = []
        for k in 0..<30 {
            events += sounder.update(pulling: true, stretch: 1.8 - 0.06 * Float(k), pan: 0, dt: 1.0 / 60)
        }
        #expect(events.last!.c < 0)
        #expect(events.last!.a < events.first!.a)
    }

    @Test func lettingGoSnapsAsHardAsItWasPulled() {
        func release(at stretch: Float) -> [SfxEvent] {
            var sounder = ElasticSounder()
            _ = sounder.update(pulling: true, stretch: stretch, pan: 0, dt: 1.0 / 60)
            return sounder.update(pulling: false, stretch: stretch, pan: 0, dt: 1.0 / 60)
        }
        let small = release(at: 0.4)
        let big = release(at: 1.8)
        #expect(small.first?.kind == .snap && big.first?.kind == .snap)
        #expect(big.first!.a > small.first!.a)
    }

    @Test func aTinyTugDoesNotSnap() {
        var sounder = ElasticSounder()
        _ = sounder.update(pulling: true, stretch: 0.02, pan: 0, dt: 1.0 / 60)
        #expect(sounder.update(pulling: false, stretch: 0.02, pan: 0, dt: 1.0 / 60).isEmpty)
    }

    @Test func theSnapComesOnlyOncePerRelease() {
        var sounder = ElasticSounder()
        _ = pull(&sounder, from: 0, step: 0.05, frames: 20)
        var events: [SfxEvent] = []
        for _ in 0..<30 { events += sounder.update(pulling: false, stretch: 0.5, pan: 0, dt: 1.0 / 60) }
        #expect(events.filter { $0.kind == .snap }.count == 1)
    }
}
