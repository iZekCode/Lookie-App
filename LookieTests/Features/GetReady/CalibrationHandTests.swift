//
//  CalibrationHandTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 11/11/26.
//

import Testing
import simd
@testable import Lookie

struct CalibrationHandTests {
    @Test func palmsComeFirstAndAtMostTwo() {
        let palms = [CalibrationHand(position: SIMD2(0.2, 0.3), isFist: true),
                     CalibrationHand(position: SIMD2(0.8, 0.3), isFist: false),
                     CalibrationHand(position: SIMD2(0.5, 0.5), isFist: false)]
        let spots = CalibrationHand.spots(palms: palms, wrists: [SIMD2(0.5, 0.9)], aspect: 1.5)
        #expect(spots == Array(palms.prefix(2)))
    }

    @Test func aWristFillsInAHandTheHandCameraMissed() {
        let palm = CalibrationHand(position: SIMD2(0.2, 0.3), isFist: true)
        let spots = CalibrationHand.spots(palms: [palm], wrists: [SIMD2(0.22, 0.32), SIMD2(0.8, 0.3)], aspect: 1.5)
        #expect(spots == [palm, CalibrationHand(position: SIMD2(0.8, 0.3), isFist: false)])
    }

    @Test func distanceCountsTheWidePictureEvenly() {
        let d = CalibrationHand.distance(SIMD2(0, 0), SIMD2(0.1, 0), aspect: 2)
        #expect(abs(d - 0.2) < 0.0001)
    }
}
