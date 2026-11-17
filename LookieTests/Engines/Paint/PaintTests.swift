//
//  PaintTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 17/11/26.
//

import Testing
import simd
@testable import Lookie

struct PaintTests {
    @Test func theOrangePaintsADeepYellow() {
        #expect(Paint.pigment(PaintTool.bee.colorIndex) == Paint.deepYellow)
    }

    @Test func theOtherColoursPaintAsThemselves() {
        for index in Paint.colors.indices where index != 3 {
            #expect(Paint.pigment(index) == Paint.colors[index])
        }
    }
}
