//
//  TemplatePathCleanerTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 13/11/26.
//

import Foundation
import Testing
@testable import Lookie

struct TemplatePathCleanerTests {
    @Test func relativeCommandsAndCommasBecomeAbsolute() {
        let d = TemplatePathCleaner.normalize("m10,20 l5-5 h10 v10 q5,5 10,0 z")
        #expect(d == "M 10 20 L 15 15 L 25 15 L 25 25 C 28.3 28.3 31.7 28.3 35 25 Z")
    }

    @Test func garbageIsRejected() {
        #expect(TemplatePathCleaner.normalize("hello") == nil)
        #expect(TemplatePathCleaner.normalize("M 10 10") == nil)
    }

    @Test func aFlatLineIsNotDrawable() {
        #expect(!TemplatePathCleaner.isDrawable(["M 0 0 L 500 0"], eyes: []))
        #expect(TemplatePathCleaner.isDrawable(["M 0 0 L 500 300"], eyes: []))
    }

    @Test func aGeneratedPictureBecomesATemplate() throws {
        let generated = GeneratedTemplate(title: " Kucing ", paths: ["M 600 300 L 700 200 L 800 300 C 900 500 700 800 600 300", "oops"],
                                          eyes: [[720, 450], [880], [880, 450]])
        let template = try #require(TemplatePathCleaner.template(from: generated, createdAt: Date(timeIntervalSince1970: 0)))
        #expect(template.title == "Kucing")
        #expect(template.paths.count == 1)
        #expect(template.eyes == [[720, 450], [880, 450]])
    }

    @Test func aPictureWithNothingToDrawIsDropped() {
        let generated = GeneratedTemplate(title: "X", paths: ["oops", "M 1 1"], eyes: [])
        #expect(TemplatePathCleaner.template(from: generated, createdAt: Date()) == nil)
    }
}
