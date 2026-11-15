//
//  LimbBundleTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import SceneKit
import Testing
import simd
@testable import Lookie

@MainActor
struct LimbBundleTests {
    private func makeBundle() -> LimbBundle {
        LimbBundle(shape: LimbBundle.Shape(),
                   roots: [(local: SIMD3(-0.05, 0, 0), outward: SIMD3(-1, 0, 0)),
                           (local: SIMD3(0.05, 0, 0), outward: SIMD3(1, 0, 0))],
                   start: .zero)
    }

    private func step(_ bundle: LimbBundle, frames: Int, body: simd_float4x4 = matrix_identity_float4x4,
                      press: Float = 0, minZ: Float = -10) {
        for i in 0..<frames {
            bundle.simulate(dt: 1.0 / 60, body: body, scale: 1, clock: Float(i) / 60, beatPulse: 0, snap: i == 0,
                            press: press, minZ: minZ)
        }
    }

    @Test func makesOneChainPerRoot() {
        let bundle = makeBundle()
        #expect(bundle.limbs.count == 2)
        #expect(bundle.limbs.allSatisfy { $0.points.count == LimbBundle.Shape().segments })
    }

    @Test func eachLimbStaysPinnedToItsRoot() {
        let bundle = makeBundle()
        step(bundle, frames: 60)
        #expect(simd_distance(bundle.limbs[0].points[0], SIMD3(-0.05, 0, 0)) < 1e-5)
        #expect(simd_distance(bundle.limbs[1].points[0], SIMD3(0.05, 0, 0)) < 1e-5)
    }

    @Test func linksStayCloseToTheirLength() {
        let bundle = makeBundle()
        step(bundle, frames: 90)
        let length = LimbBundle.Shape().segmentLength
        var total: Float = 0, count: Float = 0
        for limb in bundle.limbs {
            for i in 1..<limb.points.count {
                let d = simd_distance(limb.points[i], limb.points[i - 1])
                #expect(d < length * 2)
                total += d
                count += 1
            }
        }
        #expect(abs(total / count - length) < length * 0.15)
    }

    @Test func limbsFollowTheBodyWhenItMoves() {
        let bundle = makeBundle()
        step(bundle, frames: 30)
        var moved = matrix_identity_float4x4
        moved.columns.3 = SIMD4(2, 0, 0, 1)
        step(bundle, frames: 240, body: moved)
        #expect(abs(bundle.limbs[0].points[0].x - (2 - 0.05)) < 1e-4)
        #expect(bundle.limbs[0].points.last!.x > 1.5)
    }

    @Test func pressedLimbsNeverGoBelowTheCanvas() {
        let bundle = makeBundle()
        step(bundle, frames: 120, press: 1, minZ: 0.1)
        #expect(bundle.limbs.allSatisfy { $0.points.dropFirst().allSatisfy { $0.z >= 0.1 - 1e-6 } })
    }

    @Test func flatLimbsLayTheirTipsOnTheCanvasAsContacts() {
        let bundle = makeBundle()
        for i in 0..<120 {
            bundle.simulate(dt: 1.0 / 60, body: matrix_identity_float4x4, scale: 1, clock: Float(i) / 60, beatPulse: 0,
                            snap: i == 0, press: 1, minZ: 0.1, spread: 1)
            bundle.collectContacts(dt: 1.0 / 60, painting: true, scale: 1, contactZ: 0.13)
        }
        #expect(!bundle.contacts.isEmpty)
        #expect(bundle.contacts.allSatisfy { $0.radius >= 0.016 })
    }

    @Test func noContactsWhileNotPainting() {
        let bundle = makeBundle()
        for i in 0..<60 {
            bundle.simulate(dt: 1.0 / 60, body: matrix_identity_float4x4, scale: 1, clock: Float(i) / 60, beatPulse: 0,
                            snap: i == 0, press: 1, minZ: 0.1, spread: 1)
            bundle.collectContacts(dt: 1.0 / 60, painting: false, scale: 1, contactZ: 0.13)
        }
        #expect(bundle.contacts.isEmpty)
    }

    @Test func rebuildMakesAMeshAndHidingClearsIt() {
        let bundle = makeBundle()
        step(bundle, frames: 10)
        bundle.rebuild(scale: 1, clock: 0, hidden: false)
        #expect(bundle.node.geometry != nil)
        bundle.rebuild(scale: 1, clock: 0, hidden: true)
        #expect(bundle.node.geometry == nil)
    }

    @Test func flareKicksLimbsOutward() {
        let bundle = makeBundle()
        step(bundle, frames: 60)
        let before = bundle.limbs[1].previous[5]
        bundle.flare(1, body: matrix_identity_float4x4)
        #expect(bundle.limbs[1].previous[5].x < before.x)
    }
}
