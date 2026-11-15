//
//  SkeletonOutlineTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import CoreGraphics
import Testing
@testable import Lookie

struct SkeletonOutlineTests {
    private let rect = CGRect(x: 0, y: 0, width: 1280, height: 720)

    @Test func shouldersAreAsWideAsTheMiddleOfTheBand() {
        let expected = CGFloat((DistanceGate.nearWidth + DistanceGate.farWidth) / 2)
        #expect(abs(SkeletonOutline.shoulderFraction - expected) < 0.0001)
        let box = SkeletonOutline.path(in: rect).boundingBoxOfPath
        #expect(abs(box.width - expected * rect.width) < 1)
    }

    @Test func isCenteredAndInsideTheRect() {
        let box = SkeletonOutline.path(in: rect).boundingBoxOfPath
        #expect(abs(box.midX - rect.midX) < 1)
        #expect(rect.insetBy(dx: -0.5, dy: -0.5).contains(box))
        #expect(box.maxY == rect.maxY)
    }

    @Test func staysCenteredInAnOffsetRect() {
        let moved = CGRect(x: 100, y: 50, width: 800, height: 600)
        let box = SkeletonOutline.path(in: moved).boundingBoxOfPath
        #expect(abs(box.midX - moved.midX) < 1)
        #expect(moved.insetBy(dx: -0.5, dy: -0.5).contains(box))
    }

    @Test func scalesWithTheRect() {
        let small = SkeletonOutline.path(in: CGRect(x: 0, y: 0, width: 640, height: 360)).boundingBoxOfPath
        let large = SkeletonOutline.path(in: rect).boundingBoxOfPath
        #expect(abs(large.width / small.width - 2) < 0.01)
    }
}
