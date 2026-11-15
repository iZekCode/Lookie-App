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
        #expect(all.count == 59)
        #expect(TemplateKind.allCases.count + TemplateDesign.firstPictures.count + TemplateDesign.pictures.count
                + TemplateDesign.svgPictures.count == 59)
        #expect(Set(all.map(\.id)).count == all.count)
        #expect(all.map(\.level) == all.map(\.level).sorted())
        #expect(TemplateCatalog.levels == [1, 2, 3, 4])
        #expect(TemplateDesign.pictures.count == 20)
        for level in 1...4 {
            #expect(TemplateDesign.pictures.filter { $0.level == level }.count == 5, "level \(level)")
        }
    }

    @Test func authoredOrderHoldsTheSameTemplatesAsTheSortedList() {
        #expect(TemplateCatalog.authored.count == all.count)
        #expect(Set(TemplateCatalog.authored.map(\.id)) == Set(all.map(\.id)))
    }

    @Test func existingPaintingIDsStillResolve() {
        #expect(TemplateCatalog.kind(id: "fish") == .pebble)
        #expect(TemplateCatalog.kind(id: "turtle") == .bumpy)
        #expect(TemplateCatalog.design(id: "duck")?.title == TemplateKind.bean.title)
        #expect(TemplateCatalog.design(id: "quest-rocket")?.title == "Roket")
        #expect(TemplateCatalog.design(id: "quest-house")?.art.paths.isEmpty == false)
        #expect(TemplateCatalog.design(id: "tpl-hati")?.title == "Hati")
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

    @Test func harderPicturesHaveMoreLinesAndSpreadWider() {
        func average(_ level: Int, _ value: (TemplateDesign) -> Float) -> Float {
            let designs = TemplateDesign.pictures.filter { $0.level == level }
            return designs.map(value).reduce(0, +) / Float(designs.count)
        }
        for level in 1...3 {
            #expect(average(level) { Float($0.art.paths.count) } < average(level + 1) { Float($0.art.paths.count) })
            #expect(average(level) { $0.art.spread } < average(level + 1) { $0.art.spread })
        }
    }

    @Test func hardShapesReachTheCorners() {
        for kind in TemplateKind.allCases where kind.difficulty == .hard {
            #expect(kind.art.spread > 1, "\(kind.id) is not drawn bigger")
            let points = kind.art.shape(center: .zero, size: SIMD2(2, 1.5)).lines.flatMap { $0 }
            #expect(points.contains { $0.x < -0.7 && $0.y > 0.45 }, "\(kind.id) misses top left")
            #expect(points.contains { $0.x > 0.7 && $0.y > 0.45 }, "\(kind.id) misses top right")
            #expect(points.contains { $0.x < -0.7 && $0.y < -0.45 }, "\(kind.id) misses bottom left")
            #expect(points.contains { $0.x > 0.7 && $0.y < -0.45 }, "\(kind.id) misses bottom right")
        }
    }

    @Test func shapesAreAbstractWithoutEyes() {
        #expect(TemplateKind.allCases.allSatisfy { $0.art.eyes.isEmpty })
    }

    @Test func figmaPicturesAreTenEasyAndTenMediumWithFileNameIDs() {
        let designs = TemplateDesign.svgPictures
        #expect(designs.count == 20)
        #expect(designs.filter { $0.level == 1 }.count == 10)
        #expect(designs.filter { $0.level == 2 }.count == 10)
        #expect(designs.allSatisfy { $0.id.hasPrefix("tpl-easy-") == ($0.level == 1) })
        #expect(TemplateCatalog.design(id: "tpl-easy-01-daun")?.title == "Daun")
        #expect(TemplateCatalog.design(id: "tpl-medium-04-beruang")?.title == "Beruang")
    }

    @Test func noTemplateIsLockedBehindAnother() {
        #expect(all.allSatisfy { (1...4).contains($0.level) })
    }
}
