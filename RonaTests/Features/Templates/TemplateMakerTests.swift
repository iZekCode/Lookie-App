//
//  TemplateMakerTests.swift
//  RonaTests
//
//  Created by Filbert Naldo Wijaya on 13/11/26.
//

import Foundation
import Testing
@testable import Rona

struct TemplateMakerTests {
    @Test func aJSONReplyBecomesATemplateTheEaselCanFind() throws {
        let reply = """
        ```json
        {"title": "Kucing", "paths": ["M 600 300 L 700 200 L 800 300 L 900 200 L 1000 300 C 1050 500 900 800 800 800 C 700 800 550 500 600 300", "oops"], "eyes": [[720, 450], [880, 450]]}
        ```
        """
        let design = try TemplateMaker.design(fromJSON: reply)
        #expect(design.title == "Kucing")
        #expect(design.art.paths.count == 1)
        #expect(design.art.eyes.count == 2)
        #expect(!TemplateSketch(art: design.art).lines.isEmpty)
        #expect(TemplateCatalog.design(id: design.id) == nil)
        TemplateMakerRegistry.add(design)
        #expect(TemplateCatalog.design(id: design.id) == design)
    }

    @Test func aReplyWithNothingToDrawFails() {
        #expect(throws: TemplateMaker.Failure.self) { try TemplateMaker.design(fromJSON: "{\"title\": \"X\", \"paths\": []}") }
        #expect(throws: TemplateMaker.Failure.self) { try TemplateMaker.design(fromJSON: "sorry") }
    }
}
