//
//  GuideRouteTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 12/11/26.
//

import Testing
import simd
@testable import Lookie

struct GuideRouteTests {
    private let line = [SIMD2<Float>(0, 0), SIMD2(2, 0)]
    private let square = [SIMD2<Float>(0, 0), SIMD2(2, 0), SIMD2(2, 2), SIMD2(0, 2), SIMD2(0, 0)]

    @Test func samplesSitAnEvenStepApart() throws {
        let route = try #require(GuideRoute(lines: [line]))
        #expect(route.count >= 20 && route.count <= 22)
        for (a, b) in zip(route.samples, route.samples.dropFirst()) {
            #expect(abs(simd_distance(a, b) - GuideRoute.spacing) < 0.02)
        }
    }

    @Test func nothingToFollowGivesNoRoute() {
        #expect(GuideRoute(lines: []) == nil)
        #expect(GuideRoute(lines: [[SIMD2(1, 1)]]) == nil)
    }

    @Test func everyLineIsOnePartOfTheRoute() throws {
        let route = try #require(GuideRoute(lines: [line, [SIMD2(0, 3), SIMD2(2, 3)]]))
        #expect(route.parts.count == 2)
        #expect(route.part(of: 0) == 0)
        #expect(route.part(of: route.count - 1) == 1)
    }

    @Test func anOpenLineStopsAtItsEnds() throws {
        let route = try #require(GuideRoute(lines: [line]))
        #expect(route.advance(0, by: -5) == 0)
        #expect(route.advance(route.count - 1, by: 5) == route.count - 1)
        #expect(route.advance(3, by: 4) == 7)
    }

    @Test func aClosedLineWrapsRound() throws {
        let route = try #require(GuideRoute(lines: [square]))
        #expect(route.advance(0, by: -1) == route.count - 1)
        #expect(route.advance(route.count - 1, by: 1) == 0)
        #expect(route.advance(0, by: route.count) == 0)
    }

    @Test func stepsCountAlongAnOpenLine() throws {
        let route = try #require(GuideRoute(lines: [line]))
        #expect(route.steps(from: 3, to: 7) == 4)
        #expect(route.steps(from: 7, to: 3) == -4)
    }

    @Test func stepsOnAClosedLineGoTheShortWayRound() throws {
        let route = try #require(GuideRoute(lines: [square]))
        #expect(route.steps(from: route.count - 1, to: 1) == 2)
        #expect(route.steps(from: 1, to: route.count - 1) == -2)
    }

    @Test func nearestCanSkipPointsAlreadyDone() throws {
        let route = try #require(GuideRoute(lines: [line]))
        let anywhere = try #require(route.nearest(to: SIMD2(1, 0.5)))
        #expect(abs(route.samples[anywhere.index].x - 1) < 0.06)
        #expect(abs(anywhere.distance - 0.5) < 0.01)
        let rest = try #require(route.nearest(to: SIMD2(1, 0.5)) { route.samples[$0].x > 1.5 })
        #expect(route.samples[rest.index].x > 1.5)
    }

    @Test func directionFollowsTheLineBothWays() throws {
        let route = try #require(GuideRoute(lines: [line]))
        #expect(route.direction(at: 3, forward: true) == .east)
        #expect(route.direction(at: 10, forward: false) == .west)
        #expect(route.direction(at: route.count - 1, forward: true) == nil)
    }

    @Test func aStraightRunStopsAtTheCorner() throws {
        let route = try #require(GuideRoute(lines: [[SIMD2(0, 0), SIMD2(2, 0), SIMD2(2, 2)]]))
        let run = route.straightRun(from: 0, forward: true)
        #expect(run > 1.8 && run < 2.4)
        #expect(route.straightRun(from: 0, forward: false) == 0)
    }
}
