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

    @Test func aStillPullIsQuiet() {
        var sounder = ElasticSounder()
        _ = pull(&sounder, from: 0, step: 0.05, frames: 5)
        let events = pull(&sounder, from: 0.25, step: 0, frames: 60)
        #expect(abs(events.last?.c ?? 1) == 0)
    }

    @Test func aFasterPullIsLouder() {
        var slow = ElasticSounder()
        var fast = ElasticSounder()
        let slowLevel = abs(pull(&slow, from: 0, step: 0.01, frames: 60).last?.c ?? 0)
        let fastLevel = abs(pull(&fast, from: 0, step: 0.04, frames: 60).last?.c ?? 0)
        #expect(fastLevel > slowLevel)
    }

    @Test func aFurtherPullIsHigher() {
        var sounder = ElasticSounder()
        let events = pull(&sounder, from: 0, step: 0.03, frames: 60)
        #expect(events.first!.a < events.last!.a)
        #expect(events.allSatisfy { $0.kind == .stretch && $0.a >= 0 })
    }

    @Test func easingBackWhileHoldingSlidesDown() {
        var sounder = ElasticSounder()
        _ = pull(&sounder, from: 0, step: 0.03, frames: 60)
        var events: [SfxEvent] = []
        for k in 0..<30 {
            events += sounder.update(pulling: true, stretch: 1.8 - 0.03 * Float(k), pan: 0, dt: 1.0 / 60)
        }
        #expect(events.last!.c < 0)
        #expect(events.last!.a < events.first!.a)
    }

    @Test func lettingGoEndsTheToneAndSnapsAsHardAsItWasPulled() {
        func release(at stretch: Float) -> [SfxEvent] {
            var sounder = ElasticSounder()
            _ = sounder.update(pulling: true, stretch: stretch, pan: 0, dt: 1.0 / 60)
            return sounder.update(pulling: false, stretch: stretch, pan: 0, dt: 1.0 / 60)
        }
        let small = release(at: 0.4)
        let big = release(at: 1.8)
        #expect(small.first?.kind == .stretch && small.first!.a < 0)
        #expect(small.last?.kind == .snap && big.last?.kind == .snap)
        #expect(big.last!.a > small.last!.a)
    }

    @Test func aTinyTugEndsTheToneWithoutASnap() {
        var sounder = ElasticSounder()
        _ = sounder.update(pulling: true, stretch: 0.02, pan: 0, dt: 1.0 / 60)
        let events = sounder.update(pulling: false, stretch: 0.02, pan: 0, dt: 1.0 / 60)
        #expect(events.map(\.kind) == [.stretch])
    }

    @Test func theSnapComesOnlyOncePerRelease() {
        var sounder = ElasticSounder()
        _ = pull(&sounder, from: 0, step: 0.05, frames: 20)
        var events: [SfxEvent] = []
        for _ in 0..<30 { events += sounder.update(pulling: false, stretch: 0.5, pan: 0, dt: 1.0 / 60) }
        #expect(events.filter { $0.kind == .snap }.count == 1)
    }

    @Test func closingThePageQuietsAToneThatIsStillGoing() {
        var sounder = ElasticSounder()
        _ = pull(&sounder, from: 0, step: 0.05, frames: 5)
        #expect(sounder.reset().first?.a ?? 0 < 0)
        #expect(sounder.reset().isEmpty)
    }
}
