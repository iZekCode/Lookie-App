//
//  CalibrationLayoutTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 17/11/26.
//

import Testing
import simd
@testable import Lookie

struct CalibrationLayoutTests {
    @Test(arguments: [(1.33, 1.33), (1.78, 1.33), (1.33, 1.78), (1.6, 1.6)])
    func theSpaceLeftBetweenAndRightOfTheBucketsIsTheSame(view: Float, aspect: Float) {
        let hw: Float = 0.12
        let c = CalibrationLayout.bucketCenters(halfWidth: hw, viewWidth: view, aspect: aspect)
        let leftEdge = 0.5 - view / (2 * aspect)
        let rightEdge = 0.5 + view / (2 * aspect)
        let left = (c[0] - leftEdge) * aspect - hw
        let between = (c[1] - c[0]) * aspect - 2 * hw
        let right = (rightEdge - c[1]) * aspect - hw
        #expect(abs(left - between) < 0.0001)
        #expect(abs(right - between) < 0.0001)
        #expect(between > 0)
    }

    @Test func theBucketsStayInsideTheBucketZone() {
        for (view, aspect): (Float, Float) in [(1.33, 1.33), (1.78, 1.78), (1.33, 1.78)] {
            let centers = CalibrationLayout.bucketCenters(halfWidth: CalibrationBucket.halfWidth, viewWidth: view, aspect: aspect)
            for x in centers { #expect(CalibrationLayout.bucketZone.x.contains(x)) }
        }
    }

    @Test func animalsDoNotFlyOverTheBuckets() {
        #expect(!CalibrationLayout.isFlyable(SIMD2(0.5, 0.75)))
        #expect(CalibrationLayout.isFlyable(SIMD2(0.5, 0.4)))
        #expect(!CalibrationLayout.isClear(from: SIMD2(0.5, 0.4), to: SIMD2(0.5, 0.76)))
    }
}
