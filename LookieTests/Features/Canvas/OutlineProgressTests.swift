//
//  OutlineProgressTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 13/11/26.
//

import Testing
import simd
@testable import Lookie

struct OutlineProgressTests {
    private let line = [SIMD2<Float>(0, 0), SIMD2(3, 0)]

    @Test func aDashLightsUpOnceItsSpotIsCovered() throws {
        let route = try #require(GuideRoute(lines: [line]))
        let dashes = OutlineDashes.cut(line)
        let progress = OutlineProgress(dashes: dashes, route: route)
        #expect(progress.done(covered: Array(repeating: false, count: route.count)).allSatisfy { !$0 })
        var covered = Array(repeating: false, count: route.count)
        for index in route.samples.indices where route.samples[index].x < 1 { covered[index] = true }
        let done = progress.done(covered: covered)
        #expect(done.count == dashes.count)
        #expect(done.first == true)
        #expect(done.last == false)
    }

    @Test func everyDashIsDoneWhenTheWholeRouteIsCovered() throws {
        let route = try #require(GuideRoute(lines: [line]))
        let progress = OutlineProgress(dashes: OutlineDashes.cut(line), route: route)
        #expect(progress.done(covered: Array(repeating: true, count: route.count)).allSatisfy { $0 })
    }

    @Test func aSinglePointNeverLightsUp() throws {
        let route = try #require(GuideRoute(lines: [line]))
        let progress = OutlineProgress(dashes: [[SIMD2(1, 0)]], route: route)
        #expect(progress.done(covered: Array(repeating: true, count: route.count)) == [false])
    }
}
