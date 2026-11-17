//
//  PourPathTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 16/11/26.
//

import Testing
import simd
@testable import Lookie

struct PourPathTests {
    private let animal = SIMD2<Float>(0.2, 0.5)
    private let mouth = SIMD2<Float>(0.8, 0.6)
    private let surface = SIMD2<Float>(0.8, 0.75)

    private func point(_ t: Float) -> SIMD2<Float> {
        PourPath.point(from: animal, mouth: mouth, surface: surface, t: t, lift: 0.12)
    }

    @Test func startsAtTheAnimal() {
        #expect(simd_length(point(0) - animal) < 0.0001)
    }

    @Test func reachesTheMouthWhenTheArcEnds() {
        #expect(simd_length(point(PourPath.arcShare) - mouth) < 0.0001)
    }

    @Test func endsOnTheLiquid() {
        #expect(simd_length(point(1) - surface) < 0.0001)
    }

    @Test func risesAboveBothEndsOnTheWay() {
        let middle = point(PourPath.arcShare / 2)
        #expect(middle.y < min(animal.y, mouth.y))
    }

    @Test func comesInStraightDownOverTheMouth() {
        #expect(abs(point(PourPath.arcShare - 0.005).x - mouth.x) < 0.001)
        for t in stride(from: PourPath.arcShare, through: 1, by: 0.05) {
            #expect(abs(point(t).x - mouth.x) < 0.0001)
        }
    }

    @Test func fallsOnlyDownwardsInsideTheBucket() {
        var last = point(PourPath.arcShare).y
        for t in stride(from: PourPath.arcShare, through: 1, by: 0.05) {
            #expect(point(t).y >= last - 0.0001)
            last = point(t).y
        }
    }

    @Test func clampsOutsideTheRange() {
        #expect(point(-1) == point(0))
        #expect(point(2) == point(1))
    }

    @Test func distanceToAPathIsMeasuredToItsNearestSegment() {
        let path = [SIMD2<Float>(0, 0), SIMD2(1, 0), SIMD2(1, 1)]
        #expect(abs(PourPath.distance(from: SIMD2(0.5, 0.2), toPathThrough: path) - 0.2) < 0.0001)
        #expect(abs(PourPath.distance(from: SIMD2(1.3, 0.5), toPathThrough: path) - 0.3) < 0.0001)
        #expect(abs(PourPath.distance(from: SIMD2(-1, 0), toPathThrough: path) - 1) < 0.0001)
    }

    @Test func thereIsNoDistanceToAMissingPath() {
        #expect(PourPath.distance(from: .zero, toPathThrough: []) == .infinity)
        #expect(PourPath.distance(from: SIMD2(3, 4), toPathThrough: [.zero]) == 5)
    }
}
