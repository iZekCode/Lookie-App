//
//  ImageFillTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 11/11/26.
//

import CoreGraphics
import Testing
@testable import Lookie

struct ImageFillTests {
    @Test func aWidePictureOnAnIPadIsCutAtTheSides() {
        let rect = ImageFill.rect(imageAspect: 16.0 / 9.0, in: CGSize(width: 1200, height: 900))
        #expect(abs(rect.height - 900) < 0.01)
        #expect(abs(rect.width - 1600) < 0.01)
        #expect(abs(rect.minX + 200) < 0.01)
        #expect(rect.minY == 0)
    }

    @Test func aTallPictureIsCutAtTopAndBottom() {
        let rect = ImageFill.rect(imageAspect: 1, in: CGSize(width: 1200, height: 900))
        #expect(rect.width == 1200)
        #expect(abs(rect.minY + 150) < 0.01)
    }

    @Test func pointsLandInsideTheFill() {
        let rect = CGRect(x: -200, y: 0, width: 1600, height: 900)
        let p = ImageFill.point(SIMD2(0.5, 0.5), in: rect)
        #expect(p == CGPoint(x: 600, y: 450))
    }
}
