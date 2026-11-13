//
//  TemplateMakerPathTests.swift
//  RonaTests
//
//  Created by Filbert Naldo Wijaya on 13/11/26.
//

import Foundation
import Testing
@testable import Rona

struct TemplateMakerPathTests {
    @Test func relativeCommandsAndCommasBecomeAbsolute() {
        let d = TemplateMakerPath.normalize("m10,20 l5-5 h10 v10 q5,5 10,0 z")
        #expect(d == "M 10 20 L 15 15 L 25 15 L 25 25 C 28.3 28.3 31.7 28.3 35 25 Z")
    }

    @Test func garbageIsRejected() {
        #expect(TemplateMakerPath.normalize("hello") == nil)
        #expect(TemplateMakerPath.normalize("M 10 10") == nil)
    }

    @Test func aFlatLineIsNotDrawable() {
        #expect(!TemplateMakerPath.isDrawable(["M 0 0 L 500 0"], eyes: []))
        #expect(TemplateMakerPath.isDrawable(["M 0 0 L 500 300"], eyes: []))
    }
}
