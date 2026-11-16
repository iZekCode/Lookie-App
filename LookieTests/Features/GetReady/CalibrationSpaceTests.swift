//
//  CalibrationSpaceTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 16/11/26.
//

import Testing
import simd
@testable import Lookie

struct CalibrationSpaceTests {
    @Test func middleOfThePictureIsTheOrigin() {
        let point = CalibrationSpace.scenePoint(SIMD2(0.5, 0.5), aspect: 1.5)
        #expect(simd_length(point) < 0.0001)
    }

    @Test func rightIsPositiveXAndDownIsNegativeY() {
        let point = CalibrationSpace.scenePoint(SIMD2(0.75, 0.75), aspect: 1.5)
        #expect(point.x > 0)
        #expect(point.y < 0)
    }

    @Test func widthFollowsTheAspect() {
        #expect(abs(CalibrationSpace.scenePoint(SIMD2(1, 0.5), aspect: 1.5).x - 0.75) < 0.0001)
        #expect(abs(CalibrationSpace.scenePoint(SIMD2(0.5, 0), aspect: 1.5).y - 0.5) < 0.0001)
    }
}
