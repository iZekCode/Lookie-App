//
//  TemplateCatalogTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Foundation
import Testing
@testable import Lookie

struct TemplateCatalogTests {
    private var all: [TemplateDesign] { TemplateCatalog.all }

    @Test func catalogRunsEasyToHardWithoutDuplicates() {
        #expect(all.count == 39)
        #expect(TemplateDesign.svgPictures.count == 39)
        #expect(Set(all.map(\.id)).count == all.count)
        #expect(all.map(\.level) == all.map(\.level).sorted())
        #expect(TemplateCatalog.levels == [1, 2, 3, 4])
    }

    @Test func listKeepsTheFigmaOrder() {
        #expect(all.map(\.id) == TemplateCatalog.authored.map(\.id))
        #expect(all.first?.id == "tpl-01-geo-ellipse")
        #expect(all.last?.id == "tpl-40-dog")
    }

    @Test func levelsFollowTheFileNumbersTenAtATime() {
        #expect(TemplateCatalog.design(id: "tpl-10-star-outline")?.level == 1)
        #expect(TemplateCatalog.design(id: "tpl-11-flower-yellow")?.level == 2)
        #expect(TemplateCatalog.design(id: "tpl-29-apple")?.level == 3)
        #expect(TemplateCatalog.design(id: "tpl-33-bear")?.level == 4)
    }

    @Test func templatesAreFoundByIDAndUnknownIDsAreNot() {
        #expect(TemplateCatalog.design(id: "tpl-29-apple")?.title == "Apel")
        #expect(TemplateCatalog.design(id: "tpl-40-dog")?.title == "Anjing")
        #expect(TemplateCatalog.design(id: "tpl-hati") == nil)
        #expect(TemplateCatalog.design(id: "nope") == nil)
    }

    @Test func everyTemplateHasDrawableOutline() {
        for design in all {
            let shape = design.art.shape(center: .zero, size: SIMD2(2, 1.5))
            #expect(!shape.lines.isEmpty, "\(design.id) has no outline")
            #expect(shape.lines.allSatisfy { $0.count > 1 }, "\(design.id) has a degenerate line")
            let points = shape.lines.flatMap { $0 } + shape.eyes
            #expect(points.allSatisfy { abs($0.x) <= 1.001 && abs($0.y) <= 0.751 }, "\(design.id) overflows its box")
        }
    }

    @Test func laterPicturesAskForAWiderSweepWithoutLeavingTheCanvas() {
        func average(_ level: Int) -> Float {
            let spreads = all.filter { $0.level == level }.map(\.art.spread)
            return spreads.reduce(0, +) / Float(spreads.count)
        }
        for level in 1...3 { #expect(average(level) < average(level + 1), "level \(level)") }
        #expect(all.first?.art.spread == 1)
        #expect(average(4) > 1.15)
        #expect(all.allSatisfy { $0.art.spread <= 1.25 })
    }

    @Test func noTemplateIsLockedBehindAnother() {
        #expect(all.allSatisfy { (1...4).contains($0.level) })
    }
}
