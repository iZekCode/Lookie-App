//
//  TemplateChoiceTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Testing
@testable import Lookie

struct TemplateChoiceTests {
    @Test func aTemplateSavesItsId() {
        #expect(TemplateChoice.template(id: "tpl-apel").templateID == "tpl-apel")
    }

    @Test func aFreeCanvasSavesNoId() {
        #expect(TemplateChoice.freeCanvas.templateID == nil)
    }

    @Test func everyChoiceGoesToGetReadyWithItsId() {
        #expect(TemplateChoice.template(id: "tpl-apel").route == .instruction(templateID: "tpl-apel"))
        #expect(TemplateChoice.freeCanvas.route == .instruction(templateID: nil))
    }
}
