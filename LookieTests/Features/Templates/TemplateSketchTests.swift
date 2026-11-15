//
//  TemplateSketchTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import CoreGraphics
import Testing
@testable import Lookie

struct TemplateSketchTests {
    @Test func everyTemplateHasLinesInsideTheUnitBox() {
        for design in TemplateCatalog.authored {
            let sketch = TemplateSketch(art: design.art)
            #expect(!sketch.lines.isEmpty, "\(design.id)")
            for point in sketch.lines.flatMap({ $0 }) + sketch.eyes {
                #expect((-0.001...1.001).contains(point.x) && (-0.001...1.001).contains(point.y), "\(design.id)")
            }
        }
    }

    @Test func theLargerSideFillsTheBox() {
        for design in TemplateCatalog.authored {
            let points = TemplateSketch(art: design.art).lines.flatMap { $0 }
            let width = (points.map(\.x).max() ?? 0) - (points.map(\.x).min() ?? 0)
            let height = (points.map(\.y).max() ?? 0) - (points.map(\.y).min() ?? 0)
            #expect(max(width, height) > 0.9, "\(design.id)")
        }
    }

    @Test func yPointsDownLikeAScreen() {
        let art = OutlineArt(paths: ["M0 0 L10 0 L10 10"], eyes: [], color: .zero)
        let sketch = TemplateSketch(art: art)
        #expect(sketch.lines[0][0].y < sketch.lines[0][2].y)
    }
}
