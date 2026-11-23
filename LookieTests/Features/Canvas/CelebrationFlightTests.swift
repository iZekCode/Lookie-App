//
//  CelebrationFlightTests.swift
//  LookieTests
//
//  Created by Rizki Laeli on 23/11/26.
//

import Testing
import simd
@testable import Lookie

struct CelebrationFlightTests {
    private let half = SIMD2<Float>(3, 2)
    private let centre = SIMD2<Float>(0, 0.1)

    @Test func circlesAroundTheMessage() {
        let a = CelebrationFlight.target(slot: 0, count: 2, clock: 0, centre: centre, half: half, z: 0.4)
        let b = CelebrationFlight.target(slot: 1, count: 2, clock: 0, centre: centre, half: half, z: 0.4)
        #expect(a.x > 0)
        #expect(b.x < 0)
        #expect(a.z == 0.4)
    }

    @Test func staysInsideTheScreen() {
        for step in 0..<60 {
            let p = CelebrationFlight.target(slot: 0, count: 2, clock: Float(step) * 0.1, centre: centre, half: half, z: 0.4)
            #expect(abs(p.x) <= half.x)
            #expect(abs(p.y - centre.y) <= half.y)
        }
    }

    @Test func charactersCheerOneAfterAnother() {
        #expect(CelebrationFlight.cheerDelay(slot: 1) > CelebrationFlight.cheerDelay(slot: 0))
    }

    @Test func neverFliesOverTheWords() {
        for slot in 0..<6 {
            for step in 0..<300 {
                let p = CelebrationFlight.target(slot: slot, count: 6, clock: Float(step) * 0.05, centre: centre, half: half, z: 0.9)
                let overWords = abs(p.x - centre.x) < half.x * 0.5 && abs(p.y - centre.y) < half.y * 0.3
                #expect(!overWords)
            }
        }
    }

    @Test func risingAcrossTheMiddleBowsAroundTheWords() {
        let from = SIMD3<Float>(-1, -1.6, 0.4)
        let to = SIMD3<Float>(1, 1.6, 0.9)
        let middle = CelebrationFlight.glide(from: from, to: to, progress: 0.5, hop: 0.5, keepClear: half.x * 0.6)
        #expect(abs(middle.x) >= half.x * 0.6 - 0.001)
    }
}
